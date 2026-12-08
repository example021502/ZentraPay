package com.zentrapay.backend.services.fx;

import com.zentrapay.backend.dto.converter.ConverterDTOs.ConversionHistoryDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.ConversionQuoteDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.ConvertRequestDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.ConvertResponseDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.RatesDTO;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.repository.ConversionRepository;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.services.*;
import com.zentrapay.backend.services.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.services.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Money;
import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;

/**
 * The platform currency converter: moves money between a user's own accounts at the current rate.
 * It is how a user gets the currency a national payment needs.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class ConverterService {

    private final FxRateServices fxRateServices;
    private final CurrenciesServices currenciesServices;
    private final ConversionRepository conversionRepository;
    private final AccountsServices accountsServices;
    private final TransactionsServices transactionsServices;
    private final UsersServices usersServices;
    private final FeeRuleServices feeRuleServices;
    private final TransactionRepository transactionRepository;
    private final TransactionsFeesServices transactionsFeesServices;

    private final LedgerOperations ledgerOperations;
    private final NotificationsService notificationsService;

    // The rate from "base" to every supported currency that has a rate
    public RatesDTO rates(String base) {
        String baseCode = currenciesServices.requireSupportedCurrency(base);
        Map<String, Object> rates = new LinkedHashMap<>();
        for (String currency : currenciesServices.getCurrenciesCodes()) {
            if (currency.equalsIgnoreCase(baseCode)) {
                continue;
            }
            try {
                rates.put(currency, Money.scale(fxRateServices.latestRateFor(baseCode, currency).getRate()));
            } catch (IllegalArgumentException noRate) {
                // No rate for this pair yet - leave it out of the list
            }
        }
        return new RatesDTO(baseCode, rates);
    }

    public ConversionQuoteDTO quote(String from, String to, BigDecimal amount) {
        String source = currenciesServices.requireSupportedCurrency(from);
        String target = currenciesServices.requireSupportedCurrency(to);
        requireDifferent(source, target);
        BigDecimal money = Money.requirePositive(amount);
        FxRatesModel info = fxRateServices.rateFor(source, target);
        return new ConversionQuoteDTO(source, target, money, info.getRate(), converted(money, info.getRate()),
                info.getId(), info.getCreatedAt());
    }

    @Transactional()
    public ConvertResponseDTO convert(UUID userId, ConvertRequestDTO request) {
        String from = Money.code(request.from());
        String to = Money.code(request.to());
        requireDifferent(from, to);
        Optional<TransactionModel> earlier = transactionsServices.findByIdempotencyKey(userId, request.idempotencyKey());
        if (earlier.isPresent()) {
            return replay(earlier.get(), from, to, request.amount());
        }
        String purpose = !request.purpose().isBlank() ? request.purpose() : "Default: General day to day use.";

        UserModel user = usersServices.userFor(userId);
        usersServices.isUserActive(user.getStatus());
        String source = currenciesServices.requireSupportedCurrency(from);
        String target = currenciesServices.requireSupportedCurrency(to);
        BigDecimal amount = Money.requirePositive(request.amount());

        FxRatesModel rateInfo = fxRateServices.rateFor(request.rateId())
                .orElseGet(() -> {
                    log.info("==== THE TARGET RATE NOT FOUND, DEFAULTING TO THE LATEST RATE. =========");
                    return fxRateServices.latestRateFor(source, target);
                });

        /// CHECKING AND VALIDATING THE FROM ACCOUNT AND TO ACCOUNT....
        AccountsModel fromAccount = accountsServices.accountOf(userId, from);
        accountsServices.checkAccountActiveness(fromAccount.getStatus());
        AccountsModel toAccount = accountsServices.accountOf(userId, to);
        accountsServices.checkAccountActiveness(toAccount.getStatus());
        if (fromAccount.getId().equals(toAccount.getId())) {
            throw new RuntimeException("Invalid operation, From Account and To Account are the same.");
        }

        /// FEE RESOLUTION HERE...
        FeeRuleModel feeRule = feeRuleServices.getFeeFor(Datatypes.TransactionType.CURRENCY_CONVERSION, FeeRuleModel.Channel.WALLET, from, to);
        BigDecimal platformFee = resolveFee(feeRule, amount, from, to);
        BigDecimal gatewayFee = BigDecimal.ZERO;
        BigDecimal grossDebitAmount = resolvedAmount(amount, platformFee);
        BigDecimal totalFee = gatewayFee.add(platformFee);

        /// 1.) DEBITING OPERATION AND CONVERSION OPERATION...
        BigDecimal afterDebitBalance = accountsServices.debit(fromAccount.getId(), grossDebitAmount);
        BigDecimal convertedAmount = converted(amount, rateInfo.getRate());


        /// RECORDING THE OPERATION...
        Map<String, Object> metadata = new HashMap<>();
        metadata.put("gateway_fee", gatewayFee);
        metadata.put("platform_fee", platformFee);
        metadata.put("rate", rateInfo.getRate());

        /// ADDING TO THE TRANSACTION HISTORY TABLE....
        TransactionModel txn = newDaft(
                request.idempotencyKey(),
                amount,
                convertedAmount,
                from,
                to,
                totalFee,
                rateInfo.getRate(),
                rateInfo.getId(),
                Datatypes.TransactionStatus.INITIATED,
                Datatypes.TransactionType.CURRENCY_CONVERSION,
                Datatypes.PaymentMethod.WALLET,
                Datatypes.Gateway.INTERNAL,
                user.getId(),
                user.getEmail(),
                user.getPhoneNumber(),
                fromAccount.getZentag(),
                toAccount.getZentag(),
                purpose,
                null,
                metadata
        );
        /// PUSHING A DEBIT NOTIFICATION...
        notificationsService.newNote(
                userId,
                "Money Debited",
                "Money amounting " +
                        from +
                        " " +
                        amount +
                        " + charges: " +
                        from +
                        " " +
                        totalFee +
                        " was debited from your " +
                        fromAccount.getCurrencyCode().toUpperCase(Locale.ROOT) +
                        "wallet account.",
                Datatypes.NotificationTypes.DEBIT,
                txn.getInternalReferenceId()
        );


        String userCountryCode = usersServices.userFor(userId).getCountryCode();

        /// SAVING TO THE TRANSACTION FEES TABLE...
        transactionsFeesServices.newFeeRecord(
                txn.getId(),
                txn.getInternalReferenceId(),
                txn.getIdempotencyKey(),
                fromAccount.getZentag(),
                fromAccount.getCurrencyCode(),
                userCountryCode,
                toAccount.getZentag(),
                toAccount.getCurrencyCode(),
                userCountryCode,
                null,
                null,
                null,
                amount,
                totalFee,
                gatewayFee,
                platformFee,
                grossDebitAmount,
                "SENDER",
                feeRule.getId(),
                Datatypes.Gateway.INTERNAL,
                Utils.getRandomId(Utils.zentrapayReferencePrefix),
                txn.getStatus()
        );

        /// LEDGER DEBIT ENTERY OPERATION...
        ledgerOperations.newLedgerRecord(
                txn.getId(),
                fromAccount.getZentag(),
                Datatypes.LedgerEntryType.DEBIT,
                grossDebitAmount,
                afterDebitBalance,
                from,
                "Debited " + from + " " + grossDebitAmount + " from account : " + fromAccount.getLabel() + " for currency conversion."
        );

        /// 2.) CREDITING AND SAVING OPERATIONS
        BigDecimal afterCreditBalance = accountsServices.credit(toAccount.getId(), amount);
        txn.setStatus(Datatypes.TransactionStatus.SUCCESS);
        txn.isUpdated();
        /// LEDGER DEBIT ENTERY OPERATION...
        ledgerOperations.newLedgerRecord(
                txn.getId(),
                toAccount.getZentag(),
                Datatypes.LedgerEntryType.CREDIT,
                amount,
                afterCreditBalance,
                to,
                "Credited " + to + " " + amount + " to account : " + toAccount.getLabel() + " for currency conversion."
        );
        /// PUSHING A CREDIT NOTIFICATION...
        notificationsService.newNote(
                userId,
                "Money Credited",
                "Money amounting " +
                        to +
                        " " +
                        amount +
                        " was credited to your " +
                        toAccount.getCurrencyCode().toUpperCase(Locale.ROOT) +
                        "wallet account.",
                Datatypes.NotificationTypes.CREDIT,
                txn.getInternalReferenceId()
        );

        return response(done);
    }

    private TransactionModel newDaft(
            String idempotencyKey,
            BigDecimal fromAmount,
            BigDecimal toAmount,
            String fromCurrencyCode,
            String toCurrencyCode,
            BigDecimal fee,
            BigDecimal rate,
            UUID rateId,
            Datatypes.TransactionStatus status,
            Datatypes.TransactionType type,
            Datatypes.PaymentMethod method,
            Datatypes.Gateway gateway,
            UUID userId,
            String userName,
            String userEmail,
            String userPhoneNumber,
            String accountIdentifier,
            String purpose,
            String failureReason,
            Map<String, Object> metadata


    ) {
        TransactionModel t = new TransactionModel();
        t.setEntryId(Utils.getEntryId());
        t.setInternalReferenceId(Utils.getRandomId(Utils.CurrencyConversionPrefix));
        t.setTransferCode(null);
        t.setScope(Datatypes.TransactionScope.DOMESTIC);
        t.setIdempotencyKey(idempotencyKey);
        t.setSourceAmount(fromAmount);
        t.setDestinationAmount(toAmount);
        t.setSourceCurrencyCode(fromCurrencyCode);
        t.setDestinationCurrencyCode(toCurrencyCode);
        t.setFeeAmount(fee);
        t.setExchangeRate(rate);
        t.setRateId(rateId);
        t.setStatus(status);
        t.setTransactionType(type);
        t.setMethod(method);
        t.setGateway(gateway);
        t.setSenderId(userId);
        t.setSenderName(userName);
        t.setSenderEmail(userEmail);
        t.setSenderPhoneNumber(userPhoneNumber);
        t.setReceiverId(userId);
        t.setReceiverEmail(userEmail);
        t.setReceiverPhoneNumber(userPhoneNumber);
        t.setDestinationIdentifier(accountIdentifier);
        t.setPurpose(purpose);
        t.setFailureReason(failureReason);
        t.setMetadata(metadata);
        t.setVersion(t.getVersion() + 1);
        t.isUpdated();

        return transactionRepository.save(t);

    }

    public List<ConversionHistoryDTO> history(UUID userId) {
        return conversionRepository.findTop50ByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(c -> new ConversionHistoryDTO(c.getFromCurrencyCode(), c.getToCurrencyCode(),
                        c.getFromAmount(), c.getToAmount(), c.getCreatedAt()))
                .toList();
    }

    private ConvertResponseDTO replay(TransactionModel earlier, String from, String to, BigDecimal amount) {
        boolean same = earlier.getTransactionType() == Datatypes.TransactionType.CURRENCY_CONVERSION
                && earlier.getSourceCurrencyCode().equalsIgnoreCase(from)
                && earlier.getDestinationCurrencyCode().equalsIgnoreCase(to)
                && earlier.getSourceAmount().compareTo(amount) == 0;
        if (!same) {
            throw new IllegalArgumentException("This idempotency key was already used for a different payment");
        }
        return response(earlier);
    }

    private static ConvertResponseDTO response(TransactionModel t) {
        return new ConvertResponseDTO(t.getDestinationAmount(), t.getExchangeRate(), t.getSourceCurrencyCode(),
                t.getDestinationCurrencyCode(), t.getSourceAmount(), t.getId());
    }

    private static void requireDifferent(String from, String to) {
        if (from.equalsIgnoreCase(to)) {
            throw new IllegalArgumentException("Choose two different currencies");
        }
    }

    private static BigDecimal converted(BigDecimal amount, BigDecimal rate) {
        BigDecimal result = Utils.money(amount.multiply(rate));
        if (result.signum() <= 0) {
            throw new IllegalArgumentException("This amount is too small to convert");
        }
        return result;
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


    // The app may have been shown the rate with six decimals, as in GET /rates
    private static boolean sameRate(BigDecimal shown, BigDecimal current) {
        return shown.compareTo(current) == 0
                || shown.compareTo(current.setScale(Math.max(shown.scale(), 6), RoundingMode.HALF_UP)) == 0;
    }
}
