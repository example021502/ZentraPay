package com.zentrapay.backend.services.wallet;

import com.zentrapay.backend.dto.accounts.WalletRequestDTOs;
import com.zentrapay.backend.dto.accounts.WalletResponseDTOs;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.repository.AccountsRepository;
import com.zentrapay.backend.repository.CryptoAccountsRepository;
import com.zentrapay.backend.repository.FeesRuleRespository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Utils;
import com.zentrapay.backend.services.notifications.NotificationsServices;
import com.zentrapay.backend.services.users.UsersServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import org.springframework.data.domain.Pageable;

import javax.naming.InsufficientResourcesException;
import java.lang.module.ResolutionException;
import java.math.BigDecimal;
import java.util.*;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class WalletServices {

    private final AccountsRepository accounts;
    private final CryptoAccountsRepository cryptoAccounts;
    private final FeesRuleRespository fees;

    private final UsersServices usersServices;
    private final NotificationsServices notificationsServices;
    private final TransactionsServices transactionsServices;
    private final FxServices fxServices;
    private final LedgerOperations ledgerOperations;

    public record FeeBreakdown(
            BigDecimal feeAmount,
            BigDecimal totalDebitAmount
    ) {
    }

    /// GETTING AN ACCOUNT BY USER ID AND CURRENCY CODE
    @Transactional(readOnly = true)
    public Optional<AccountsModel> accountFor(UUID userId, String currencyCode) {
        return accounts.findByUserIdAndCurrencyCodeIgnoreCase(userId, currencyCode);
    }

    /// GETTING ALL THE USER WALLET ACCOUNTS
    @Transactional(readOnly = true)
    public WalletResponseDTOs.AllAccountsResponseDTO all(UUID userId) {
        List<WalletResponseDTOs.DigitalFiatAccount> fiatAccounts = accounts.getAllByUserId(userId).stream()
                .map(this::toFiatDTO).toList();

        List<WalletResponseDTOs.CryptoAccount> cryptos = cryptoAccounts.getAllByUserId(userId).stream()
                .map(this::toCryptoDTO).toList();

        return new WalletResponseDTOs.AllAccountsResponseDTO(fiatAccounts, cryptos);
    }

    /// NEW DIGITAL FIAT ACCOUNT...
    @Transactional
    public WalletResponseDTOs.DigitalFiatAccount newDigitalFiatAccount(UUID userId, WalletRequestDTOs.NewDigitalFiatAccountRequest req) {
        UserModel user = usersServices.userFor(userId);
        String label = req.label();
        String currencyCode = req.currencyCode();
        Optional<AccountsModel> existing = accounts.findByUserIdAndCurrencyCodeIgnoreCase(userId, currencyCode);
        if (existing.isPresent()) {
            throw new ResolutionException("Account holding " + currencyCode + " already exists.");
        }
        return toFiatDTO(newFiatAccount(user, label, currencyCode));
    }


    /// CHECKING IF THERE EXISTS A DEFAULT CRYPTO ACCOUNT...
    private boolean checkDefaultFiatAccount(UUID userId) {
        return accounts.existsByUserIdAndStatus(userId, Datatypes.AccountStatus.ACTIVE);
    }

    /// ==========================================================
    /// MINI MAPPING AND SAVING THE NEW ACCOUNT....
    /// ==========================================================
    private AccountsModel newFiatAccount(UserModel user, String label, String currencyCode) {
        boolean defaultExists = checkDefaultFiatAccount(user.getId());
        AccountsModel a = new AccountsModel();
        a.setId(user.getId());
        a.setZentag(Utils.getZentag(currencyCode, label));
        a.setCurrencyCode(currencyCode);
        a.setStatus(Datatypes.AccountStatus.ACTIVE);
        a.setAccountType(Datatypes.AccountTypes.USER);
        a.setPhoneNumber(user.getPhoneNumber());
        a.setLabel(label);
        a.setEmail(user.getEmail());
        a.setBalance(BigDecimal.ZERO);
        a.setDefault(!defaultExists);
        return accounts.save(a);
    }

    /// ===============================================================
    /// NEW CRYPTO ACCOUNT...
    /// ===============================================================
    @Transactional
    public WalletResponseDTOs.CryptoAccount newCryptoAccount(UUID userId, WalletRequestDTOs.NewCryptoAccountRequest req) {
        notificationsServices.newNote(
                userId,
                "Crypto Account",
                "Failed to create a crypto account! Service not available at the moment.",
                Datatypes.NotificationTypes.SYSTEM,
                null
        );
        throw new RuntimeException("Services not available at the moment.");
        /// ==========================================================
        /// --------- TO BE IMPLEMENTED LATER...
        /// ==========================================================
//        UserModel user = usersServices.userFor(userId);
//        String label = req.label();
//        String networkName = req.networkName();
//        String networkCode = req.networkCode();
//        String currencyCode = req.currencyCode();
//        Optional<CryptoAccountsModel> existing = cryptoAccounts.findByUserIdAndCurrencyCodeIgnoreCase(userId, currencyCode);
//        if (existing.isPresent()) {
//            throw new ResolutionException("Account holding " + currencyCode + " already exists.");
//        }
//        return toCryptoDTO(newCryptoAccount(user, label, currencyCode, networkName, networkCode));
//
    }

    private CryptoAccountsModel newCryptoAccount(UserModel user, String label, String currencyCode, String networkName, String networkCode) {
        boolean defaultExists = checkDefaultCryptoAccount(user.getId());
        CryptoAccountsModel a = new CryptoAccountsModel();
        a.setId(user.getId());
        a.setLabel(label);
        a.setNetworkName(networkName);
        a.setNetworkCode(networkCode);
        a.setCurrencyCode(currencyCode);
        a.setStatus(Datatypes.AccountStatus.ACTIVE);
        a.setBalance(BigDecimal.ZERO);
        a.setDefault(!defaultExists);
        return cryptoAccounts.save(a);
    }

    /// CHECKING IF THERE EXISTS A DEFAULT CRYPTO ACCOUNT...
    private boolean checkDefaultCryptoAccount(UUID userId) {
        return cryptoAccounts.existsByUserIdAndStatus(userId, Datatypes.AccountStatus.ACTIVE);
    }

    /// MAPPING ALL DIGITAL FIAT ACCOUNTS TO RESPONSE DTO
    private WalletResponseDTOs.DigitalFiatAccount toFiatDTO(AccountsModel a) {
        return new WalletResponseDTOs.DigitalFiatAccount(
                a.getId(),
                a.getZentag(),
                a.getCurrencyCode(),
                a.getStatus(),
                a.getPhoneNumber(),
                a.getLabel(),
                a.getBalance(),
                a.isDefault(),
                a.getCreatedAt()
        );
    }

    /// MAPPING THE CRYPTO ACCOUNTS TO RESPONSE DTO
    private WalletResponseDTOs.CryptoAccount toCryptoDTO(CryptoAccountsModel a) {
        return new WalletResponseDTOs.CryptoAccount(
                a.getId(),
                a.getCurrencyCode(),
                a.getNetworkName(),
                a.getNetworkCode(),
                a.getAddress(),
                a.isDefault(),
                a.getBalance(),
                a.getStatus(),
                a.getLabel(),
                a.getCreatedAt()
        );
    }

    /// GETTING WALLET HISTORY
    @Transactional(readOnly = true)
    public WalletResponseDTOs.History history(UUID userId, Pageable page) {
        checkUser(userId);
        return transactionsServices.getHistory(userId, page);
    }

    /// VERIFY USER ACCOUNT EXISTS AND IS ACTIVE
    private void checkUser(UUID userId) {
        if (usersServices.notActive(usersServices.userFor(userId).getStatus())) {
            throw new RuntimeException("user not active.");
        }
    }

    /// =================================================================
    /// ----------- MAKING A TRANSACTION.
    /// =================================================================
    public WalletResponseDTOs.Transaction pay(UUID userId, WalletRequestDTOs.TransferRequest req) throws InsufficientResourcesException {
        UserModel sender = usersServices.userFor(userId);
        usersServices.verifyPin(sender, req.pin());
        Datatypes.TransactionType transactionType = req.transactionType();

        return switch (transactionType) {
            case P2P_TRANSFER -> Wallet2WalletTransfer(sender, req);
//            case WITHDRAWAL -> Wallet2ExternalTransfer(sender, req);
            default -> throw new IllegalArgumentException("Invalid transaction type.");
        };
    }

    /// ====================================
    /// ------ WALLET TO WALLET TRANSACTION
    /// ====================================
    /// Comment: Executes an atomic wallet-to-wallet transfer including fee calculation, optional FX conversion, debit, ledger draft/completion, and receiver credit
    @Transactional
    public WalletResponseDTOs.Transaction Wallet2WalletTransfer(UserModel sender, WalletRequestDTOs.TransferRequest req) throws InsufficientResourcesException {
        // Comment: Ensure sender user account is active before processing funds
        if (usersServices.notActive(sender.getStatus())) {
            throw new RuntimeException("user not active.");
        }

        // Comment: Prevent duplicate settlement if the same idempotency key is replayed
        if (req.idempotencyKey() != null && !req.idempotencyKey().isBlank()) {
            Optional<TransactionModel> existingTxn = transactionsServices.transactionFor(req.idempotencyKey());
            if (existingTxn.isPresent()) {
                return toTransactionDTO(existingTxn.get(), sender.getId());
            }
        }

        String sourceCurrencyCode = Utils.normalizeCurrency(req.transfer().sourceCurrencyCode());
        String destinationCurrencyCode = Utils.normalizeCurrency(req.transfer().destinationCurrencyCode());
        BigDecimal sourceAmount = req.transfer().sourceAmount();

        if (sourceAmount == null || sourceAmount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Source amount must be greater than zero.");
        }

        // Comment: 1. Resolve and validate the sender's wallet account
        AccountsModel senderAccount = accountFor(sender.getId(), sourceCurrencyCode)
                .orElseGet(() -> primaryAccountFor(sender.getId()));

        if (!Utils.normalizeCurrency(senderAccount.getCurrencyCode()).equals(sourceCurrencyCode)) {
            throw new RuntimeException(
                    "Cross currency services are not available at the moment. Please create an account for "
                            + sourceCurrencyCode + " to process this transaction for now."
            );
        }
        verifyAccountStatus(senderAccount.getStatus());

        // Comment: 2. Resolve and validate the receiver user and destination wallet account
        UserModel receiver = usersServices.userFor(req.user().userId());
        if (receiver.getId().equals(sender.getId())) {
            throw new IllegalArgumentException("Cannot transfer funds to the same user account.");
        }
        if (usersServices.notActive(receiver.getStatus())) {
            throw new RuntimeException("Receiver account is not active.");
        }

        AccountsModel receiverAccount = accountFor(receiver.getId(), destinationCurrencyCode).orElseGet(() -> primaryAccountFor(receiver.getId()));
        verifyAccountStatus(receiverAccount.getStatus());

        String effectiveTargetCurrency = Utils.normalizeCurrency(receiverAccount.getCurrencyCode());

        // Comment: 3. Fetch and select the best-fitting fee rule and calculate fee + total debit amount
        List<FeeRuleModel> rules = fees.findMatchingRules(
                req.transactionType(),
                FeeRuleModel.Channel.WALLET,
                sourceCurrencyCode,
                effectiveTargetCurrency,
                sourceAmount
        );
        FeeRuleModel rule = selectBestFeeRule(
                rules,
                sourceCurrencyCode,
                effectiveTargetCurrency
        );


        FeeBreakdown feeBreakdown = calculateFeeBreakdown(rule, sourceAmount);
        BigDecimal feeAmount = feeBreakdown.feeAmount();
        BigDecimal totalDebitAmount = feeBreakdown.totalDebitAmount();

        // Comment: 4. Resolve FX rate and compute destination amount
        FxServices.FxConversionResult fxResolution = fxServices.resolveFxConversion(
                sourceAmount,
                sourceCurrencyCode,
                effectiveTargetCurrency,
                rule.getFxMarkupBps()
        );
        BigDecimal exchangeRate = fxResolution.exchangeRate();
        UUID rateId = fxResolution.rateId();
        BigDecimal destinationAmount = fxResolution.convertedAmount();

        /// ===============================================================================
        /// Comment: 5. Debit sender account atomically and prepare transaction metadata
        /// ===============================================================================
        BigDecimal afterDebitBalance = debit(senderAccount.getId(), totalDebitAmount);

        Map<String, Object> metadata = new HashMap<>();
        metadata.put("feeRuleId", rule.getId());
        metadata.put("feeModel", rule.getFeeModel().name());
        metadata.put("fee", feeAmount);
        metadata.put("totalDebitAmount", totalDebitAmount);
        metadata.put("rate", exchangeRate);
        metadata.put("rateId", rateId);
        metadata.put("senderBalanceAfterDebit", afterDebitBalance);

        String purpose = (req.purpose() != null && !req.purpose().isBlank())
                ? req.purpose().trim()
                : "Default: General Transfer";

        String receiverZentag = req.user().zentag() != null
                ? req.user().zentag()
                : receiverAccount.getZentag();

        /// Comment: 6. Create transaction draft/record before crediting receiver wallet
        TransactionModel txn = transactionsServices.newDraft(
                null,
                null,
                Datatypes.TransactionScope.DOMESTIC,
                req.idempotencyKey(),
                sourceAmount,
                destinationAmount,
                sourceCurrencyCode,
                effectiveTargetCurrency,
                feeAmount,
                exchangeRate,
                rateId,
                Datatypes.TransactionStatus.PENDING,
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
                senderAccount.getZentag(),
                receiverZentag,
                "ZENTRAPAY",
                null,
                purpose,
                null,
                metadata
        );
        notificationsServices.newNote(
                sender.getId(),
                "Money sent.",
                "Amount of " +
                        sourceCurrencyCode +
                        " " +
                        sourceAmount +
                        " + charges of : " +
                        sourceCurrencyCode +
                        " " +
                        feeAmount +
                        " was deducted from your " +
                        senderAccount.getCurrencyCode() +
                        " " +
                        "account(" + senderAccount.getLabel() + ")",
                Datatypes.NotificationTypes.DEBIT,
                txn.getInternalReferenceId()
        );
        ledgerOperations.newRecord(
                txn,
                Datatypes.LedgerEntryType.DEBIT,
                afterDebitBalance
        );


        /// ======================================================================================
        /// Comment: 7. Credit receiver's resolved account and mark transaction completed
        /// ======================================================================================
        BigDecimal afterCreditBalance = credit(receiverAccount.getId(), destinationAmount);
        txn.setStatus(Datatypes.TransactionStatus.SUCCESS);
        txn.isUpdated();

        notificationsServices.newNote(
                receiver.getId(),
                "Money receiverd.",
                "Amount of " +
                        destinationCurrencyCode +
                        " " +
                        destinationAmount +
                        " was credited to your " +
                        receiverAccount.getCurrencyCode() +
                        " " +
                        "account(" + receiverAccount.getLabel() + ")",
                Datatypes.NotificationTypes.CREDIT,
                txn.getInternalReferenceId()
        );

        ledgerOperations.newRecord(
                txn,
                Datatypes.LedgerEntryType.CREDIT,
                afterCreditBalance
        );

        return toTransactionDTO(txn, sender.getId());
    }

    /// =======================================
    /// ----- APPLYING THE FEES AND CALCULATING THE TOTAL AMOUNT TO BE DEDUCTED
    /// =======================================
    // Comment: Calculates total amount to debit (transfer amount + resolved fee clamped by minFee/maxFee and currency scale)
    private BigDecimal resolveAmount(
            FeeRuleModel feeRule,
            BigDecimal sourceAmount
    ) {
        if (feeRule == null) {
            throw new IllegalArgumentException("FeeRuleModel must not be null.");
        }
        if (sourceAmount == null || sourceAmount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Source amount must be greater than zero.");
        }

        FeeRuleModel.FeeModel model = feeRule.getFeeModel();
        if (model == null) {
            throw new IllegalStateException("FeeModel is missing on fee rule: " + feeRule.getId());
        }

        BigDecimal flatFee = feeRule.getFlatFee() != null ? feeRule.getFlatFee() : BigDecimal.ZERO;
        BigDecimal percentageFeeRate = feeRule.getPercentageFee() != null ? feeRule.getPercentageFee() : BigDecimal.ZERO;

        // Comment: 1. Compute raw fee based on FLAT, PERCENTAGE, or HYBRID model
        BigDecimal rawFee = switch (model) {
            case FLAT -> flatFee;
            case PERCENTAGE -> sourceAmount.multiply(percentageFeeRate);
            case HYBRID -> flatFee.add(sourceAmount.multiply(percentageFeeRate));
        };

        // Comment: Round fee to the source currency's minor-unit precision using half-up rounding
        BigDecimal resolvedFee = Utils.money(rawFee);

        // Comment: 2. Apply fee floor (minFee) and fee ceiling (maxFee), NOT minAmount/maxAmount
        if (feeRule.getMinFee() != null) {
            BigDecimal minFeeScaled = Utils.money(feeRule.getMinFee());
            if (resolvedFee.compareTo(minFeeScaled) < 0) {
                resolvedFee = minFeeScaled;
            }
        }

        if (feeRule.getMaxFee() != null) {
            BigDecimal maxFeeScaled = Utils.money(feeRule.getMaxFee());
            if (resolvedFee.compareTo(maxFeeScaled) > 0) {
                resolvedFee = maxFeeScaled;
            }
        }

        // Comment: 3. Return total amount to deduct from the sender's debited balance
        BigDecimal normalizedSourceAmount = Utils.money(sourceAmount);
        return normalizedSourceAmount.add(resolvedFee);
    }

    /// ======= RESOLVING FULL NAME
    public String fullName(String first, String last) {
        return first + " " + last;
    }

    private WalletResponseDTOs.Transaction toTransactionDTO(TransactionModel t, UUID userId) {
        return new WalletResponseDTOs.Transaction(
                t.getId(),
                Utils.getDirection(userId, t.getSenderId()),
                t.getInternalReferenceId(),
                t.getScope(),
                t.getIdempotencyKey(),
                Utils.getSignedAmount(t.getSenderId(), userId, t.getSourceCurrencyCode(), t.getDestinationCurrencyCode(), t.getSourceAmount(), t.getDestinationAmount()),
                t.getStatus(),
                t.getTransactionType(),
                t.getMethod(),
                t.getGateway(),
                t.getSenderName(),
                t.getReceiverName(),
                t.getPurpose(),
                t.getFailureReason(),
                t.getMetadata(),
                t.getCreatedAt(),
                t.getUpdatedAt()
        );
    }


    /// ==================================================
    /// ---- SELECTING THE BASE FITTING FEE RULE
    /// ==================================================
    // Comment: Picks the single best FeeRuleModel from candidate matches using currency specificity and tier threshold
    public FeeRuleModel selectBestFeeRule(
            List<FeeRuleModel> candidates,
            String sourceCurrency,
            String targetCurrency
    ) {
        if (candidates == null || candidates.isEmpty()) {
            throw new IllegalStateException(
                    "No active fee rule found for " + sourceCurrency + " -> " + targetCurrency
            );
        }

        String normalizedSource = sourceCurrency.trim().toUpperCase();
        String normalizedTarget = targetCurrency.trim().toUpperCase();

        // Comment: Rank 0 = exact source & target currency match; Rank 1 = wildcard/fallback target
        // Comment: Prefer the highest minAmount bracket (most specific tier)
        // Comment: Deterministic tie-breaker so selection never flickers across runs
        return candidates.stream()
                .filter(FeeRuleModel::isActive).min(Comparator
                        // Comment: Rank 0 = exact source & target currency match; Rank 1 = wildcard/fallback target
                        .comparingInt((FeeRuleModel r) -> {
                            boolean exactSource = normalizedSource.equalsIgnoreCase(r.getSourceCurrency());
                            boolean exactTarget = normalizedTarget.equalsIgnoreCase(r.getTargetCurrency());
                            if (exactSource && exactTarget) {
                                return 0;
                            }
                            if (exactSource && ("*".equals(r.getTargetCurrency()) || "ALL".equalsIgnoreCase(r.getTargetCurrency()))) {
                                return 1;
                            }
                            return 2;
                        })
                        // Comment: Prefer the highest minAmount bracket (most specific tier)
                        .thenComparing(
                                FeeRuleModel::getMinAmount,
                                Comparator.nullsLast(Comparator.reverseOrder())
                        )
                        // Comment: Deterministic tie-breaker so selection never flickers across runs
                        .thenComparing(
                                FeeRuleModel::getId,
                                Comparator.nullsLast(Comparator.naturalOrder())
                        ))
                .orElseThrow(() -> new IllegalStateException(
                        "No eligible active fee rule for " + normalizedSource + " -> " + normalizedTarget
                ));
    }


    /// =============================================
    /// --------- DEBITING OPERATION
    /// =============================================
    private BigDecimal debit(UUID accountId, BigDecimal amount) throws InsufficientResourcesException {
        return accounts.debit(accountId, amount)
                .orElseThrow(() -> new InsufficientResourcesException(
                        "Insufficient balance."
                ));
    }

    /// =============================================
    /// --------- CREDITING OPERATION
    /// =============================================
    private BigDecimal credit(UUID accountId, BigDecimal amount) throws InsufficientResourcesException {
        return accounts.credit(accountId, amount)
                .orElseThrow(() -> new InsufficientResourcesException(
                        "Failed to credit the receiver's account."
                ));
    }

    /// ================================================
    /// ------ CHECK IF WALLET ACCOUNT IS ACTIVE
    /// ================================================
    private void verifyAccountStatus(Datatypes.AccountStatus status) {
        if (!Datatypes.AccountStatus.ACTIVE.equals(status)) {
            throw new RuntimeException("Your account is currently " + status);
        }
    }

    /// ================== GETTING THE PRIMARY ACCOUNT FOR USER BY USER IF
    public AccountsModel primaryAccountFor(UUID userId) {
        return accounts.getAccountByUserIdAndIsDefaultTrue(userId, Datatypes.AccountStatus.ACTIVE).orElseThrow(() -> new RuntimeException("No primary account defined."));
    }

    /// ================================================================================================
    /// --------------- CALCULATING THE FEES BREKDOWN...
    /// ================================================================================================
    // Comment: Resolves the clamped fee amount and total debit amount (sourceAmount + feeAmount) for a given fee rule
    private FeeBreakdown calculateFeeBreakdown(FeeRuleModel feeRule, BigDecimal sourceAmount) {
        if (feeRule == null) {
            throw new IllegalArgumentException("FeeRuleModel must not be null.");
        }
        if (sourceAmount == null || sourceAmount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Source amount must be greater than zero.");
        }

        FeeRuleModel.FeeModel model = feeRule.getFeeModel();
        if (model == null) {
            throw new IllegalStateException("FeeModel is missing on fee rule: " + feeRule.getId());
        }

        BigDecimal flatFee = feeRule.getFlatFee() != null ? feeRule.getFlatFee() : BigDecimal.ZERO;
        BigDecimal percentageFeeRate = feeRule.getPercentageFee() != null ? feeRule.getPercentageFee() : BigDecimal.ZERO;

        // Comment: Compute raw fee according to FLAT, PERCENTAGE, or HYBRID pricing model
        BigDecimal rawFee = switch (model) {
            case FLAT -> flatFee;
            case PERCENTAGE -> sourceAmount.multiply(percentageFeeRate);
            case HYBRID -> flatFee.add(sourceAmount.multiply(percentageFeeRate));
        };

        // Comment: Normalize fee scale using Utils.money and clamp against minFee floor and maxFee ceiling
        BigDecimal resolvedFee = Utils.money(rawFee);

        if (feeRule.getMinFee() != null) {
            BigDecimal minFeeScaled = Utils.money(feeRule.getMinFee());
            if (resolvedFee.compareTo(minFeeScaled) < 0) {
                resolvedFee = minFeeScaled;
            }
        }

        if (feeRule.getMaxFee() != null) {
            BigDecimal maxFeeScaled = Utils.money(feeRule.getMaxFee());
            if (resolvedFee.compareTo(maxFeeScaled) > 0) {
                resolvedFee = maxFeeScaled;
            }
        }

        // Comment: Normalize source amount and return both the separate fee and total debit figure
        BigDecimal normalizedSource = Utils.money(sourceAmount);
        BigDecimal totalDebit = normalizedSource.add(resolvedFee);

        return new FeeBreakdown(resolvedFee, totalDebit);
    }

}
