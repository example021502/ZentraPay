// Comment: Handles idempotent payment initialization across wallet, bank, and mobile money channels
package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.transaction.TransactionPageDTO;
import com.zentrapay.backend.dto.transaction.requests.TransactionRequest;
import com.zentrapay.backend.dto.transaction.response.TransactionResponse;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.services.AccountsLimit.AccountsLimitServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Utils;
import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.jspecify.annotations.NonNull;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
@Transactional(rollbackFor = Exception.class)
public class TransactionsServices {

    private final TransactionRepository transactions;
    private final EntityManager entityManager;
    private final UsersServices usersServices;
    private final AccountsServices accountsServices;
    private final AccountsLimitServices accountsLimitServices;
    private final CountriesServices countriesServices;
    private final PinService pinService;
    private final LedgerOperations ledgerOperations;
    private final FeeRuleServices feeRuleServices;
    private final NotificationsService notificationsService;
    private final CurrenciesServices currenciesServices;

    private final FxRateServices fxRateServices;
    private final BanksServices banksServices;
    private final GatewayServices gatewayServices;

    @Transactional(readOnly = true)
    public TransactionPageDTO getHistory(UUID userId, int page, int size) {
        int safeSize = size > 0 ? Math.min(size, 100) : 20;
        int safePage = Math.max(page, 0);
        Page<TransactionModel> result = transactions.findUserHistory(
                userId, PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.DESC, "createdAt")));
        return new TransactionPageDTO(
                result.getContent().stream().map(txn -> toDto(txn, userId)).toList(),
                result.getNumber(),
                result.getSize(),
                result.getTotalElements(),
                result.getTotalPages());
    }

    public TransactionResponse toDto(TransactionModel t, UUID userId) {
        Map<String, Object> metadata = new HashMap<>();
        metadata.put("fee", t.getFeeAmount());
        metadata.put("rate", t.getExchangeRate());

        return new TransactionResponse(
                t.getId(),
                t.getInternalReferenceId(),
                Utils.getDirection(userId, t.getSenderId()),
                t.getScope(),
                t.getIdempotencyKey(),
                Utils.getSignedAmount(
                        t.getSenderId(),
                        userId,
                        t.getSourceCurrencyCode(),
                        t.getDestinationCurrencyCode(),
                        t.getSourceAmount(),
                        t.getDestinationAmount()
                ),
                t.getStatus(),
                t.getTransactionType(),
                t.getMethod(),
                t.getGateway(),
                t.getSenderId(),
                t.getSenderName(),
                t.getSenderEmail(),
                t.getSenderPhoneNumber(),
                t.getReceiverId(),
                t.getReceiverName(),
                t.getReceiverEmail(),
                t.getReceiverPhoneNumber(),
                t.getDestinationIdentifier(),
                t.getPurpose(),
                t.getFailureReason(),
                metadata,
                t.getCreatedAt()
        );
    }

    @Transactional
    public TransactionModel save(TransactionModel t) {
        return transactions.save(t);
    }

    @Transactional(readOnly = true)
    public TransactionModel transactionOf(UUID transactionId) {
        return transactions.findById(transactionId)
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
    }

    @Transactional(readOnly = true)
    public Optional<TransactionModel> findByIdempotencyKey(UUID userId, String idempotencyKey) {
        return transactions.findBySenderIdAndIdempotencyKey(userId, idempotencyKey);
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public TransactionModel getAndLockTransaction(UUID transactionId) {
        TransactionModel txn = transactions.findByIdForUpdate(transactionId)
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
        entityManager.refresh(txn);
        return txn;
    }

    // Comment: Validates request, replays matching idempotent transactions, and routes by receiver type
    @Transactional(rollbackFor = Exception.class)
    public TransactionResponse initialize(UUID userId, TransactionRequest req) throws IllegalAccessException {
        if (req == null || !req.isReceiverDetailsValid()) {
            throw new IllegalArgumentException("Invalid receiver details.");
        }
        if (req.idempotencyKey() == null || req.idempotencyKey().isBlank()) {
            throw new IllegalArgumentException("Idempotency key is required.");
        }

        Optional<TransactionModel> earlier = findByIdempotencyKey(userId, req.idempotencyKey());
        if (earlier.isPresent()) {
            return replay(earlier.get(), userId, req);
        }

        UserModel sender = usersServices.userFor(userId);
        pinService.requireValid(sender, req.pin());

        return switch (req.receiverType()) {
            case WALLET -> walletToWalletTransfer(sender, req);
            case BANK -> walletToBankTransfer(sender, req);
            case MOBILE_MONEY -> walletToMobileMoneyTransfer(sender, req);
        };
    }

    @Transactional
    // Comment: Executes domestic wallet-to-wallet transfer with fee, debit, credit, ledger, and notifications
    private TransactionResponse walletToWalletTransfer(UserModel sender, TransactionRequest req) throws IllegalAccessException {
        log.info("===== PROCESSING WALLET TRANSFER.... =======");
        String currencyCode = req.transfer().currencyCode().trim().toUpperCase();
        BigDecimal amount = req.transfer().amount();

        FeeRuleModel feeRule = feeRuleServices.getFeeFor(
                req.transactionType(),
                FeeRuleModel.Channel.WALLET,
                currencyCode,
                currencyCode
        );
        BigDecimal fee = resolveFee(feeRule, amount, currencyCode, currencyCode);
        BigDecimal totalDebit = resolvedAmount(amount, fee);
        /// 1.) SENDER ACCOUNT VERIFICATION AND VALIDATION....
        AccountsModel senderAccount = validateActiveSenderAccount(sender.getId(), currencyCode);
        accountsLimitServices.checkLimit(sender.getKycTier(), Datatypes.TransactionDirection.OUTBOUND, totalDebit, currencyCode);
        accountsServices.checkEnoughBalance(senderAccount.getBalance(), totalDebit);

        /// 1.) RECEIVER ACCOUNT VERIFICATION AND VALIDATION....
        AccountsModel receiverAccount = accountsServices.accountOf(
                req.wallet().userId(), currencyCode, req.wallet().zentag());
        if (!accountsServices.isAccountActive(receiverAccount.getStatus())) {
            throw new IllegalStateException("Receiver wallet account is currently " + receiverAccount.getStatus() + ".");
        }

        UserModel receiver = usersServices.userFor(req.wallet().userId());
        if (!countriesServices.sameCountry(sender.getCountryCode(), receiver.getCountryCode())) {
            throw new IllegalStateException("Receiver is in a different country; use ZRemit for cross-border transfers.");
        }
        accountsLimitServices.checkLimit(receiver.getKycTier(), Datatypes.TransactionDirection.INBOUND, amount, currencyCode);

        String purpose = (req.purpose() != null && !req.purpose().isBlank())
                ? req.purpose()
                : "Default: Wallet transfer";

        Map<String, Object> metadata = new HashMap<>();
        metadata.put("fee", fee);
        metadata.put("rate", amount);

        /// DEBITING OPERATION....
        BigDecimal senderBalanceAfterDebit = accountsServices.debit(senderAccount.getId(), totalDebit);

        TransactionModel txn = newDraft(
                null,
                Datatypes.TransactionScope.DOMESTIC,
                req.idempotencyKey(),
                amount,
                amount,
                currencyCode,
                currencyCode,
                fee,
                BigDecimal.ONE,
                null,
                Datatypes.TransactionStatus.INITIATED,
                req.transactionType(),
                Datatypes.PaymentMethod.WALLET,
                Datatypes.Gateway.INTERNAL,
                sender.getId(),
                fullName(sender.getFirstName(), sender.getLastName()),
                sender.getEmail(),
                sender.getPhoneNumber(),
                receiver.getId(),
                fullName(receiver.getFirstName(), receiver.getLastName()),
                receiver.getEmail(),
                receiver.getPhoneNumber(),
                receiverAccount.getZentag(),
                purpose,
                null,
                metadata
        );

        ledgerOperations.newLedgerRecord(
                txn.getId(),
                senderAccount.getId().toString(),
                Datatypes.LedgerEntryType.DEBIT,
                totalDebit,
                senderBalanceAfterDebit,
                currencyCode,
                "Debited " + currencyCode + " " + totalDebit + " from " + senderAccount.getLabel()
                        + " to " + receiverAccount.getZentag()
        );

        txn.setStatus(Datatypes.TransactionStatus.PENDING);
        txn.isUpdated();
        txn = transactions.save(txn);

        /// CREDITING OPERATION....
        BigDecimal receiverBalanceAfterCredit = accountsServices.credit(receiverAccount.getId(), amount);
        ledgerOperations.newLedgerRecord(
                txn.getId(),
                receiverAccount.getId().toString(),
                Datatypes.LedgerEntryType.CREDIT,
                amount,
                receiverBalanceAfterCredit,
                currencyCode,
                "Credited " + currencyCode + " " + amount + " to " + receiverAccount.getZentag()
                        + " from " + sender.getEmail()
        );

        txn.setStatus(Datatypes.TransactionStatus.SUCCESS);
        txn.isUpdated();
        TransactionModel savedTxn = transactions.save(txn);

        notificationsService.newNote(
                sender.getId(),
                "Money Sent",
                "You sent " + currencyCode + " " + amount + " to " + receiverAccount.getZentag()
                        + ". Ref: " + savedTxn.getInternalReferenceId(),
                Datatypes.NotificationTypes.DEBIT,
                savedTxn.getInternalReferenceId()
        );
        notificationsService.newNote(
                receiver.getId(),
                "Money Received",
                "You received " + currencyCode + " " + amount + " from "
                        + fullName(sender.getFirstName(), sender.getLastName())
                        + ". Ref: " + savedTxn.getInternalReferenceId(),
                Datatypes.NotificationTypes.CREDIT,
                savedTxn.getInternalReferenceId()
        );

        return toDto(savedTxn, sender.getId());
    }

    @Transactional
    // Comment: Executes wallet-to-bank payout transfer with debit, ledger entry, status tracking, and notification
    private TransactionResponse walletToBankTransfer(UserModel sender, TransactionRequest req) throws IllegalAccessException {

        String currencyCode = req.transfer().currencyCode().trim().toUpperCase();
        BigDecimal amount = req.transfer().amount();

        FeeRuleModel feeRule = feeRuleServices.getFeeFor(
                req.transactionType(),
                FeeRuleModel.Channel.BANK,
                currencyCode,
                currencyCode
        );

        BigDecimal fee = resolveFee(feeRule, amount, currencyCode, currencyCode);
        BigDecimal totalDebit = resolvedAmount(amount, fee);

        /// 1.) RESOLVING THE SENDER ACCOUNT AND ACCOUNT VALIDATION....
        AccountsModel senderAccount = validateActiveSenderAccount(sender.getId(), currencyCode);
        accountsLimitServices.checkLimit(sender.getKycTier(), Datatypes.TransactionDirection.OUTBOUND, totalDebit, currencyCode);
        accountsServices.checkEnoughBalance(senderAccount.getBalance(), totalDebit);

        /// RECEIVER AND DESTINATION VALIDATION...
        String bankCode = req.bank().bankCode();
        String bankName = req.bank().bankName();
        String accountName = req.bank().accountName();
        String destinationIdentifier = req.bank().receiverIdentifier();

        BanksModel bank = banksServices.bankFor(bankCode, bankName, sender.getCountryCode(), countriesServices.countryFor(sender.getCountryCode()));

        String purpose = (req.purpose() != null && !req.purpose().isBlank())
                ? req.purpose()
                : "Default: Bank transfer";

        /// 2.) DEBITING LEG OPERATION....
        BigDecimal balanceAfterDebit = accountsServices.debit(senderAccount.getId(), totalDebit);

        Map<String, Object> metadata = new HashMap<>();
        metadata.put("fee", fee);
        metadata.put("rate", null);

        /// INSERTING A NEW TRANSACTION...
        TransactionModel txn = newDraft(
                null,
                Datatypes.TransactionScope.DOMESTIC,
                req.idempotencyKey(),
                amount,
                amount,
                currencyCode,
                currencyCode,
                fee,
                BigDecimal.ONE,
                null,
                Datatypes.TransactionStatus.INITIATED,
                req.transactionType(),
                Datatypes.PaymentMethod.BANK_TRANSFER,
                null,
                sender.getId(),
                fullName(sender.getFirstName(), sender.getLastName()),
                sender.getEmail(),
                sender.getPhoneNumber(),
                null,
                accountName,
                null,
                null,
                destinationIdentifier,
                purpose,
                null,
                metadata
        );

        ledgerOperations.newLedgerRecord(
                txn.getId(),
                senderAccount.getId().toString(),
                Datatypes.LedgerEntryType.DEBIT,
                totalDebit,
                balanceAfterDebit,
                currencyCode,
                "Debited " + currencyCode + " " + amount + " from " + senderAccount.getLabel()
                        + " for bank transfer to " + destinationIdentifier
        );

        // Comment: Mark PENDING while bank rail settles asynchronously or via gateway webhook; set SUCCESS if instant
        txn.setStatus(Datatypes.TransactionStatus.PENDING);
        TransactionModel savedTxn = transactions.save(txn);

        notificationsService.newNote(
                sender.getId(),
                "Money Sent",
                "Bank transfer of " + currencyCode + " " + amount + "+ fee:" + fee + " to " + accountName
                        + " (" + destinationIdentifier + ") is processing. Ref: " + savedTxn.getInternalReferenceId(),
                Datatypes.NotificationTypes.DEBIT,
                savedTxn.getInternalReferenceId()
        );

        /// CREDITING LEG OPERATION...


        return toDto(
                gatewayServices.payToBank(
                        sender.getId(),
                        sender.getEmail(),
                        sender.getFirstName(),
                        sender.getLastName(),
                        sender.getPhoneNumber(),
                        sender.getCountryCode(),
                        bank,
                        accountName,
                        destinationIdentifier,
                        amount,
                        currencyCode,
                        txn.getPurpose(),
                        "ext_" + txn.getInternalReferenceId(),
                        savedTxn
                ),
                sender.getId()
        );
    }

    // Comment: Executes wallet-to-mobile-money transfer with debit, ledger entry, status tracking, and notification
    private TransactionResponse walletToMobileMoneyTransfer(UserModel sender, TransactionRequest req) throws IllegalAccessException {
        String currencyCode = req.transfer().currencyCode().trim().toUpperCase();
        BigDecimal amount = req.transfer().amount();

        String providerName = req.mobileMoney().providerName();
        String providerCode = req.mobileMoney().providerCode();
        String accountName = req.mobileMoney().accountName();
        String accountIdentifier = req.mobileMoney().receiverIdentifier();
        Datatypes.PayoutType payoutType = Datatypes.PayoutType.MOBILE_MONEY;

        String purpose = (req.purpose() != null && !req.purpose().isBlank())
                ? req.purpose()
                : "Default: Mobile money transfer";

        FeeRuleModel feeRule = feeRuleServices.getFeeFor(
                req.transactionType(),
                FeeRuleModel.Channel.MOBILE_MONEY,
                currencyCode,
                currencyCode
        );
        BigDecimal fee = resolveFee(feeRule, amount, currencyCode, currencyCode);
        BigDecimal totalDebit = resolvedAmount(amount, fee);

        AccountsModel senderAccount = validateActiveSenderAccount(sender.getId(), currencyCode);
        accountsLimitServices.checkLimit(sender.getKycTier(), Datatypes.TransactionDirection.OUTBOUND, totalDebit, currencyCode);
        accountsServices.checkEnoughBalance(senderAccount.getBalance(), totalDebit);

        /// 1.) DEBITING OPERATION....
        BigDecimal debitAmount = accountsServices.debit(senderAccount.getId(), totalDebit);
        Map<String, Object> m = new HashMap<>();
        m.put("fee", fee);
        m.put("rate", null);

        TransactionModel txn = newDraft(
                null,
                Datatypes.TransactionScope.DOMESTIC,
                req.idempotencyKey(),
                amount,
                amount,
                currencyCode,
                currencyCode,
                fee,
                BigDecimal.ONE,
                null,
                Datatypes.TransactionStatus.INITIATED,
                req.transactionType(),
                Datatypes.PaymentMethod.MOBILE_MONEY,
                null,
                sender.getId(),
                fullName(sender.getFirstName(), sender.getLastName()),
                sender.getEmail(),
                sender.getPhoneNumber(),
                null,
                accountName,
                null,
                null,
                accountIdentifier,
                purpose,
                null,
                m
        );

        BigDecimal balanceAfterDebit = accountsServices.debit(senderAccount.getId(), totalDebit);
        ledgerOperations.newLedgerRecord(
                txn.getId(),
                senderAccount.getId().toString(),
                Datatypes.LedgerEntryType.DEBIT,
                totalDebit,
                balanceAfterDebit,
                currencyCode,
                "Debited " + currencyCode + " " + totalDebit + " from " + senderAccount.getLabel()
                        + " for mobile money transfer to " + accountIdentifier
        );

        txn.setStatus(Datatypes.TransactionStatus.PENDING);
        TransactionModel savedTxn = transactions.save(txn);

        notificationsService.newNote(
                sender.getId(),
                "Withdrawal Initiated",
                "Mobile money transfer of " + currencyCode + " " + amount + " to " + accountName
                        + " (" + accountName + ") is processing. Ref: " + savedTxn.getInternalReferenceId(),
                Datatypes.NotificationTypes.DEBIT,
                savedTxn.getInternalReferenceId()
        );

        return toDto(savedTxn, sender.getId());
    }

    private AccountsModel validateActiveSenderAccount(UUID userId, String currencyCode) {
        AccountsModel account = accountsServices.accountOf(userId, currencyCode);
        if (!accountsServices.isAccountActive(account.getStatus())) {
            throw new IllegalStateException(
                    "Your account is currently " + account.getStatus()
                            + ". Reach out to Zentrapay team to resolve this issue.");
        }
        return account;
    }

    // Comment: Computes FLAT, PERCENTAGE, or HYBRID fee in BigDecimal with scale 4
    private BigDecimal resolveFee(
            FeeRuleModel feeRule,
            BigDecimal amount,
            String sourceCurrencyCode,
            String destinationCurrencyCode
    ) {
        if (sourceCurrencyCode.isBlank() || destinationCurrencyCode.isBlank()) {
            throw new RuntimeException("Missing source and destination currency code.");
        }
        if (currenciesServices.sameCurrency(sourceCurrencyCode, "USD")) {
            return switch (feeRule.getFeeModel()) {
                case FLAT: {
                    yield Utils.money(feeRule.getFlatFee());
                }
                case PERCENTAGE: {
                    yield Utils.money(amount.multiply(feeRule.getPercentageFee()));
                }
                case HYBRID: {
                    BigDecimal fee = getFee(feeRule.getFlatFee(), amount, feeRule, feeRule.getMinFee(), feeRule.getMaxFee());

                    yield Utils.money(fee);
                }
            };
        } else {
            FxRatesModel rate = fxRateServices.latestRateFor("USD", sourceCurrencyCode);
            if (rate == null) {
                throw new RuntimeException("Rate data missing.");
            }
            return switch (feeRule.getFeeModel()) {
                case FLAT: {
                    yield Utils.money(feeRule.getFlatFee().multiply(rate.getRate()));
                }
                case PERCENTAGE: {
                    yield Utils.money(amount.multiply(feeRule.getPercentageFee().multiply(rate.getRate())));
                }
                case HYBRID: {
                    BigDecimal fee = getFee(feeRule.getFlatFee().multiply(rate.getRate()), amount, feeRule, feeRule.getMinFee().multiply(rate.getRate()), feeRule.getMaxFee().multiply(rate.getRate()));

                    yield Utils.money(fee);
                }
            };


        }

    }

    private static BigDecimal getFee(BigDecimal feeRule, BigDecimal amount, FeeRuleModel feeRule1, BigDecimal feeRule2, BigDecimal feeRule3) {
        BigDecimal fee = feeRule.add(amount.multiply(feeRule1.getPercentageFee()));
        if (feeRule1.getMinFee() != null && fee.compareTo(feeRule2) < 0) {
            fee = feeRule2;
        }
        if (feeRule1.getMaxFee() != null && fee.compareTo(feeRule3) > 0) {
            fee = feeRule3;
        }
        return fee;
    }

    private BigDecimal resolvedAmount(BigDecimal amount, BigDecimal fee) {
        return amount.add(fee);
    }

    private TransactionResponse replay(TransactionModel existing, UUID userId, TransactionRequest req) {
        boolean same = existing.getTransactionType().equals(req.transactionType())
                && existing.getSourceAmount().compareTo(req.transfer().amount()) == 0
                && existing.getSourceCurrencyCode().equalsIgnoreCase(req.transfer().currencyCode().trim());
        if (!same) {
            throw new IllegalArgumentException("This idempotency key was already used for a different payment");
        }
        return toDto(existing, userId);
    }

    public TransactionModel newDraft(
            String transferCode,
            Datatypes.TransactionScope scope,
            String idempotencyKey,
            BigDecimal sourceAmount,
            BigDecimal destinationAmount,
            String sourceCurrencyCode,
            String destinationCurrencyCode,
            BigDecimal fee,
            BigDecimal rate,
            UUID rateId,
            Datatypes.TransactionStatus status,
            Datatypes.TransactionType type,
            Datatypes.PaymentMethod method,
            Datatypes.Gateway gateway,
            UUID senderId,
            String senderName,
            String senderEmail,
            String senderPhoneNumber,
            UUID receiverId,
            String accountName,
            String receiverEmail,
            String receiverPhoneNumber,
            String destinationIdentifier,
            String purpose,
            String failureReason,
            Map<String, Object> metadata
    ) {
        TransactionModel t = new TransactionModel();
        t.setEntryId(Utils.getEntryId());
        t.setInternalReferenceId(Utils.getRandomId(Utils.getInternalReferencePrefix));
        t.setTransferCode(transferCode);
        t.setScope(scope);
        t.setIdempotencyKey(idempotencyKey);
        t.setSourceAmount(sourceAmount);
        t.setDestinationAmount(destinationAmount);
        t.setSourceCurrencyCode(sourceCurrencyCode);
        t.setDestinationCurrencyCode(destinationCurrencyCode);
        t.setFeeAmount(fee);
        t.setExchangeRate(rate);
        t.setRateId(rateId);
        t.setStatus(status);
        t.setTransactionType(type);
        t.setMethod(method);
        t.setGateway(gateway);
        t.setSenderId(senderId);
        t.setSenderName(senderName);
        t.setSenderEmail(senderEmail);
        t.setSenderPhoneNumber(senderPhoneNumber);
        t.setReceiverId(receiverId);
        t.setReceiverName(accountName);
        t.setReceiverEmail(receiverEmail);
        t.setReceiverPhoneNumber(receiverPhoneNumber);
        t.setDestinationIdentifier(destinationIdentifier);
        t.setPurpose(purpose);
        t.setMetadata(metadata);
        t.setFailureReason(failureReason);
        long currentVersion = t.getVersion() != null ? t.getVersion() : 0L;
        t.setVersion(currentVersion + 1L);

        return transactions.save(t);
    }

    private String fullName(String first, String last) {
        String safeFirst = first != null ? first.trim() : "";
        String safeLast = last != null ? last.trim() : "";
        return (safeFirst + " " + safeLast).trim();
    }
}