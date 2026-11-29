package com.zentrapay.backend.service.payment;

import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.LedgerEntryModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.BillPaymentRepository;
import com.zentrapay.backend.repository.LedgerEntryRepository;
import com.zentrapay.backend.repository.RemittancesRepository;
import com.zentrapay.backend.service.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.common.Money;
import com.zentrapay.backend.service.common.Utils;
import com.zentrapay.backend.service.notification.NotificationsService;
import com.zentrapay.backend.service.transaction.TransactionsServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Set;
import java.util.UUID;

/**
 * The only place where balances change. Each public method is one database transaction in which the
 * balance, the transaction row and the ledger entry are written together or not at all.
 * <p>
 * Payments that leave the platform are debited first (debitForPayout), then the gateway is called
 * outside any database transaction, then the result is recorded (markSubmitted / complete / refund).
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class LedgerOperations {

    private static final String REFERENCE_PREFIX = "zp-";
    private static final Set<Datatypes.TransactionStatus> OPEN_STATUSES =
            Set.of(Datatypes.TransactionStatus.INITIATED, Datatypes.TransactionStatus.PENDING);

    private final LedgerEntryRepository ledgerEntryRepository;
    private final BillPaymentRepository billPaymentRepository;
    private final RemittancesRepository remittancesRepository;
    private final AccountsServices accountsServices;
    private final TransactionsServices transactionsServices;
    private final NotificationsService notificationsService;

    // The reference sent to a gateway; it maps straight back to our transaction
    public static String gatewayReference(TransactionModel txn) {
        return REFERENCE_PREFIX + txn.getId();
    }

    public static UUID transactionIdFromReference(String reference) {
        if (reference == null || !reference.startsWith(REFERENCE_PREFIX)) {
            return null;
        }
        try {
            return UUID.fromString(reference.substring(REFERENCE_PREFIX.length()));
        } catch (IllegalArgumentException e) {
            return null;
        }
    }

    // Money moving between two accounts on the platform: both legs happen in one transaction
    @Transactional
    public TransactionModel transferBetweenAccounts(TransactionModel draft, UUID fromAccountId, UUID toAccountId) {
        if (fromAccountId.equals(toAccountId)) {
            throw new IllegalArgumentException("The two accounts must be different");
        }
        // Always lock in the same order, so two opposite transfers cannot deadlock
        boolean fromFirst = fromAccountId.compareTo(toAccountId) < 0;
        AccountsModel first = accountsServices.lock(fromFirst ? fromAccountId : toAccountId);
        AccountsModel second = accountsServices.lock(fromFirst ? toAccountId : fromAccountId);
        AccountsModel from = fromFirst ? first : second;
        AccountsModel to = fromFirst ? second : first;

        requireOwnedActive(from, draft.getSenderId(), draft.getSourceCurrencyCode());
        requireOwnedActive(to, draft.getReceiverId(), draft.getDestinationCurrencyCode());

        BigDecimal fromBalance = accountsServices.debit(from, totalDebit(draft));
        BigDecimal toBalance = accountsServices.credit(to, draft.getDestinationAmount());

        draft.setEntryId(Utils.getEntryId());
        draft.setStatus(Datatypes.TransactionStatus.SUCCESS);
        TransactionModel txn = transactionsServices.save(draft);

        boolean ownAccounts = txn.getSenderId().equals(txn.getReceiverId());
        entry(txn, "D", from, Datatypes.LedgerEntryType.DEBIT, totalDebit(txn), fromBalance,
                ownAccounts ? "Converted to " + to.getCurrencyCode() : "Sent to " + txn.getReceiverName());
        entry(txn, "C", to, Datatypes.LedgerEntryType.CREDIT, txn.getDestinationAmount(), toBalance,
                ownAccounts ? "Converted from " + from.getCurrencyCode() : "Received from " + txn.getSenderName());

        if (ownAccounts) {
            notify(txn.getSenderId(), txn, "Currency converted",
                    "You converted " + Money.format(txn.getSourceCurrencyCode(), totalDebit(txn)) + " to "
                            + Money.format(txn.getDestinationCurrencyCode(), txn.getDestinationAmount()),
                    Datatypes.NotificationTypes.CREDIT);
        } else {
            notify(txn.getSenderId(), txn, "Money Sent",
                    "You sent " + Money.format(txn.getSourceCurrencyCode(), txn.getAmount()) + " to " + txn.getReceiverName(),
                    Datatypes.NotificationTypes.DEBIT);
            notify(txn.getReceiverId(), txn, "Money Received",
                    "You received " + Money.format(txn.getDestinationCurrencyCode(), txn.getDestinationAmount())
                            + " from " + txn.getSenderName(),
                    Datatypes.NotificationTypes.CREDIT);
        }
        return txn;
    }

    // Takes the money (amount plus fee) before a gateway is asked to deliver it
    @Transactional
    public TransactionModel debitForPayout(TransactionModel draft, UUID accountId) {
        AccountsModel account = accountsServices.lock(accountId);
        requireOwnedActive(account, draft.getSenderId(), draft.getSourceCurrencyCode());
        BigDecimal balance = accountsServices.debit(account, totalDebit(draft));
        draft.setEntryId(Utils.getEntryId());
        draft.setStatus(Datatypes.TransactionStatus.INITIATED);
        TransactionModel txn = transactionsServices.save(draft);
        entry(txn, "D", account, Datatypes.LedgerEntryType.DEBIT, totalDebit(txn), balance,
                "Payment to " + txn.getReceiverName());
        return txn;
    }

    // Recorded before the gateway call, so reconciliation knows whom to ask if we never hear back
    @Transactional
    public TransactionModel assignGateway(UUID transactionId, Datatypes.Gateway gateway) {
        TransactionModel txn = transactionsServices.getAndLockTransaction(transactionId);
        if (OPEN_STATUSES.contains(txn.getStatus())) {
            txn.setGateway(gateway);
            txn = transactionsServices.save(txn);
        }
        return txn;
    }

    // The gateway accepted the payment; it is either already settled or still on its way
    @Transactional
    public TransactionModel markSubmitted(UUID transactionId, Datatypes.Gateway gateway,
                                          String externalReference, String transferCode, boolean settled) {
        TransactionModel txn = transactionsServices.getAndLockTransaction(transactionId);
        if (!OPEN_STATUSES.contains(txn.getStatus())) {
            return txn;
        }
        txn.setGateway(gateway);
        if (externalReference != null) {
            txn.setExternalReferenceId(externalReference);
        }
        if (transferCode != null) {
            txn.setTransferCode(transferCode);
        }
        txn.setStatus(settled ? Datatypes.TransactionStatus.SUCCESS : Datatypes.TransactionStatus.PENDING);
        txn = transactionsServices.save(txn);
        syncLinkedRecords(txn);
        if (settled) {
            notifySuccess(txn);
        }
        return txn;
    }

    // Final confirmation from a gateway. Safe to call more than once
    @Transactional
    public boolean complete(UUID transactionId) {
        TransactionModel txn = transactionsServices.getAndLockTransaction(transactionId);
        if (!OPEN_STATUSES.contains(txn.getStatus())) {
            log.info("Ledger: {} already {} - ignoring confirmation", txn.getInternalReferenceId(), txn.getStatus());
            return false;
        }
        txn.setStatus(Datatypes.TransactionStatus.SUCCESS);
        txn = transactionsServices.save(txn);
        syncLinkedRecords(txn);
        notifySuccess(txn);
        return true;
    }

    // Returns the money of a payout that will never arrive (or was reversed). Safe to call more than once
    @Transactional
    public boolean refund(UUID transactionId, boolean reversal, String reason) {
        TransactionModel txn = transactionsServices.getAndLockTransaction(transactionId);
        boolean open = OPEN_STATUSES.contains(txn.getStatus());
        boolean settledThenReversed = reversal && txn.getStatus() == Datatypes.TransactionStatus.SUCCESS;
        if (!open && !settledThenReversed) {
            log.info("Ledger: {} is {} - nothing to refund", txn.getInternalReferenceId(), txn.getStatus());
            return false;
        }
        AccountsModel account = accountsServices.lock(
                accountsServices.requireAccount(txn.getSenderId(), txn.getSourceCurrencyCode()).getId());
        BigDecimal balance = accountsServices.credit(account, totalDebit(txn));
        entry(txn, "R", account, Datatypes.LedgerEntryType.CREDIT, totalDebit(txn), balance,
                "Refund: " + txn.getInternalReferenceId());
        txn.setStatus(settledThenReversed ? Datatypes.TransactionStatus.REVERSED : Datatypes.TransactionStatus.FAILED);
        txn.setFailureReason(truncate(reason == null ? "The payment failed at the payment gateway" : reason));
        txn = transactionsServices.save(txn);
        syncLinkedRecords(txn);
        notify(txn.getSenderId(), txn, "Payment Failed",
                "Your payment of " + Money.format(txn.getSourceCurrencyCode(), txn.getAmount()) + " to "
                        + txn.getReceiverName() + " did not go through. The money was returned to your account.",
                Datatypes.NotificationTypes.PAYOUT_FAILED);
        return true;
    }

    // A top-up that is waiting for the user to pay: no money has moved yet
    @Transactional
    public TransactionModel recordFundingAttempt(TransactionModel draft) {
        draft.setEntryId(Utils.getEntryId());
        draft.setStatus(Datatypes.TransactionStatus.PENDING);
        return transactionsServices.save(draft);
    }

    /**
     * Credits a top-up the gateway confirms was paid. A top-up marked failed or expired earlier is still
     * credited, because the gateway now reports that the money arrived. Never credits twice.
     */
    @Transactional
    public boolean creditFunding(UUID transactionId, BigDecimal paidAmount, String paidCurrency) {
        TransactionModel txn = transactionsServices.getAndLockTransaction(transactionId);
        if (!isFunding(txn) || txn.getStatus() == Datatypes.TransactionStatus.SUCCESS
                || txn.getStatus() == Datatypes.TransactionStatus.REVERSED) {
            log.info("Ledger: funding {} is {} - ignoring", txn.getInternalReferenceId(), txn.getStatus());
            return false;
        }
        boolean currencyMatches = paidCurrency != null && paidCurrency.equalsIgnoreCase(txn.getDestinationCurrencyCode());
        boolean amountMatches = paidAmount != null && paidAmount.compareTo(txn.getAmount()) >= 0;
        if (!currencyMatches || !amountMatches) {
            log.error("Ledger: funding {} MISMATCH - expected {} {} but gateway reports {} {}. NOT credited.",
                    txn.getInternalReferenceId(), txn.getAmount(), txn.getDestinationCurrencyCode(), paidAmount, paidCurrency);
            txn.setStatus(Datatypes.TransactionStatus.FAILED);
            txn.setFailureReason("Paid amount did not match the request - needs manual review");
            transactionsServices.save(txn);
            return false;
        }
        AccountsModel account = accountsServices.lock(
                accountsServices.requireAccount(txn.getReceiverId(), txn.getDestinationCurrencyCode()).getId());
        BigDecimal balance = accountsServices.credit(account, txn.getAmount());
        entry(txn, "F", account, Datatypes.LedgerEntryType.CREDIT, txn.getAmount(), balance,
                "Account funding: " + txn.getInternalReferenceId());
        txn.setStatus(Datatypes.TransactionStatus.SUCCESS);
        txn.setFailureReason(null);
        txn = transactionsServices.save(txn);
        notify(txn.getReceiverId(), txn, "Account Funded",
                "Your account was topped up with " + Money.format(txn.getDestinationCurrencyCode(), txn.getAmount()) + ".",
                Datatypes.NotificationTypes.CREDIT);
        return true;
    }

    @Transactional
    public boolean failFunding(UUID transactionId, String reason) {
        TransactionModel txn = transactionsServices.getAndLockTransaction(transactionId);
        if (!isFunding(txn) || !OPEN_STATUSES.contains(txn.getStatus())) {
            return false;
        }
        txn.setStatus(Datatypes.TransactionStatus.FAILED);
        txn.setFailureReason(truncate(reason == null ? "Checkout failed at the payment gateway" : reason));
        txn = transactionsServices.save(txn);
        notify(txn.getReceiverId(), txn, "Account Funding Failed",
                "Your attempt to add " + Money.format(txn.getDestinationCurrencyCode(), txn.getAmount())
                        + " to your account did not go through.",
                Datatypes.NotificationTypes.SYSTEM);
        return true;
    }

    // Money leaving an account into a platform product (savings goal, investment, loan repayment)
    @Transactional
    public TransactionModel debitInternal(TransactionModel draft, UUID accountId, String narration,
                                          String notifyTitle, String notifyMessage) {
        AccountsModel account = accountsServices.lock(accountId);
        requireOwnedActive(account, draft.getSenderId(), draft.getSourceCurrencyCode());
        BigDecimal balance = accountsServices.debit(account, totalDebit(draft));
        draft.setEntryId(Utils.getEntryId());
        draft.setStatus(Datatypes.TransactionStatus.SUCCESS);
        TransactionModel txn = transactionsServices.save(draft);
        entry(txn, "D", account, Datatypes.LedgerEntryType.DEBIT, totalDebit(txn), balance, narration);
        notify(txn.getSenderId(), txn, notifyTitle, notifyMessage, Datatypes.NotificationTypes.DEBIT);
        return txn;
    }

    // Money arriving in an account from a platform product
    @Transactional
    public TransactionModel creditInternal(TransactionModel draft, UUID accountId, String narration,
                                           String notifyTitle, String notifyMessage) {
        AccountsModel account = accountsServices.lock(accountId);
        requireOwnedActive(account, draft.getReceiverId(), draft.getDestinationCurrencyCode());
        BigDecimal balance = accountsServices.credit(account, draft.getDestinationAmount());
        draft.setEntryId(Utils.getEntryId());
        draft.setStatus(Datatypes.TransactionStatus.SUCCESS);
        TransactionModel txn = transactionsServices.save(draft);
        entry(txn, "C", account, Datatypes.LedgerEntryType.CREDIT, txn.getDestinationAmount(), balance, narration);
        notify(txn.getReceiverId(), txn, notifyTitle, notifyMessage, Datatypes.NotificationTypes.CREDIT);
        return txn;
    }

    private void requireOwnedActive(AccountsModel account, UUID ownerId, String currencyCode) {
        if (!account.getUserId().equals(ownerId) || !account.getCurrencyCode().equalsIgnoreCase(currencyCode)) {
            throw new IllegalArgumentException("The account does not match this payment");
        }
        accountsServices.requireActive(account);
    }

    private static boolean isFunding(TransactionModel txn) {
        return switch (txn.getTransactionType()) {
            case CASH_IN_CARD, CASH_IN_BANK, CASH_IN_MOMO, WALLET_FUNDING -> true;
            default -> false;
        };
    }

    private static BigDecimal totalDebit(TransactionModel txn) {
        return txn.getFeeAmount() == null ? txn.getAmount() : txn.getAmount().add(txn.getFeeAmount());
    }

    private void entry(TransactionModel txn, String leg, AccountsModel account, Datatypes.LedgerEntryType type,
                       BigDecimal amount, BigDecimal runningBalance, String narration) {
        LedgerEntryModel entry = new LedgerEntryModel();
        entry.setTransactionId(txn.getId());
        entry.setEntryId(txn.getEntryId() + "_" + leg);
        entry.setAccountReference(account.getZentag());
        entry.setType(type);
        entry.setAmount(amount);
        entry.setRunningBalance(runningBalance);
        entry.setCurrencyCode(account.getCurrencyCode());
        entry.setNarration(truncate(narration));
        ledgerEntryRepository.save(entry);
    }

    // Bill payments and remittances carry their own status, which follows the transaction
    private void syncLinkedRecords(TransactionModel txn) {
        billPaymentRepository.findByTransactionId(txn.getId()).ifPresent(bill -> {
            bill.setStatus(txn.getStatus());
            billPaymentRepository.save(bill);
        });
        remittancesRepository.findByTransactionId(txn.getId()).ifPresent(remittance -> {
            remittance.setStatus(remittanceStatus(txn.getStatus()));
            remittancesRepository.save(remittance);
        });
    }

    public static String remittanceStatus(Datatypes.TransactionStatus status) {
        return switch (status) {
            case SUCCESS, RECEIVED -> "SUCCESS";
            case REVERSED -> "REVERSED";
            case FAILED, EXPIRED -> "FAILED";
            default -> "PENDING";
        };
    }

    private void notifySuccess(TransactionModel txn) {
        notify(txn.getSenderId(), txn, "Payment Successful",
                "Your payment of " + Money.format(txn.getSourceCurrencyCode(), txn.getAmount()) + " to "
                        + txn.getReceiverName() + " was successful.",
                Datatypes.NotificationTypes.PAYOUT_COMPLETED);
    }

    private void notify(UUID userId, TransactionModel txn, String title, String message,
                        Datatypes.NotificationTypes type) {
        notificationsService.pushNotification(userId, title, message, type, txn.getInternalReferenceId());
    }

    private static String truncate(String text) {
        return text == null || text.length() <= 250 ? text : text.substring(0, 250);
    }
}
