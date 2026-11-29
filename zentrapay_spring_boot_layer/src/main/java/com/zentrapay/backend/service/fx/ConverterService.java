package com.zentrapay.backend.service.fx;

import com.zentrapay.backend.dto.converter.ConverterDTOs.ConversionHistoryDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.ConversionQuoteDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.ConvertRequestDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.ConvertResponseDTO;
import com.zentrapay.backend.dto.converter.ConverterDTOs.RatesDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.ConversionModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.ConversionRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.service.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.service.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.common.IdempotencyKeys;
import com.zentrapay.backend.service.common.Money;
import com.zentrapay.backend.service.common.Utils;
import com.zentrapay.backend.service.payment.LedgerOperations;
import com.zentrapay.backend.service.transaction.TransactionsServices;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

/**
 * The platform currency converter: moves money between a user's own accounts at the current rate.
 * It is how a user gets the currency a national payment needs.
 */
@Service
@RequiredArgsConstructor
public class ConverterService {

    private final ExchangeRateService exchangeRateService;
    private final CurrenciesServices currenciesServices;
    private final ConversionRepository conversionRepository;
    private final AccountsServices accountsServices;
    private final UserRepository userRepository;
    private final LedgerOperations ledgerOperations;
    private final TransactionsServices transactionsServices;
    private final TransactionTemplate transactionTemplate;

    // The rate from "base" to every supported currency that has a rate
    public RatesDTO rates(String base) {
        String baseCode = currenciesServices.requireSupportedCurrency(base);
        Map<String, String> rates = new LinkedHashMap<>();
        for (String currency : currenciesServices.getCurrenciesCodes()) {
            if (currency.equalsIgnoreCase(baseCode)) {
                continue;
            }
            try {
                rates.put(currency, exchangeRateService.rate(baseCode, currency)
                        .setScale(6, RoundingMode.HALF_UP).toPlainString());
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
        ExchangeRateService.RateInfo info = exchangeRateService.current(source, target);
        return new ConversionQuoteDTO(source, target, money, info.rate(), converted(money, info.rate()),
                info.rateId(), info.effectiveAt());
    }

    public ConvertResponseDTO convert(UUID userId, ConvertRequestDTO request) {
        String from = Money.code(request.from());
        String to = Money.code(request.to());
        boolean keyed = request.idempotencyKey() != null && !request.idempotencyKey().isBlank();
        String clientKey = keyed ? request.idempotencyKey().trim() : "cnv-" + UUID.randomUUID();
        if (keyed) {
            Optional<TransactionModel> earlier = transactionsServices.findByIdempotencyKey(userId, clientKey);
            if (earlier.isPresent()) {
                return replay(earlier.get(), from, to, request.amount());
            }
        }

        UserModel user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        if (user.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("Your account is " + user.getStatus().name().toLowerCase() + " at the moment");
        }
        String source = currenciesServices.requireSupportedCurrency(from);
        String target = currenciesServices.requireSupportedCurrency(to);
        requireDifferent(source, target);
        BigDecimal amount = Money.requirePositive(request.amount());

        ExchangeRateService.RateInfo info = exchangeRateService.current(source, target);
        if (request.expectedRate() != null && !sameRate(request.expectedRate(), info.rate())) {
            throw new IllegalArgumentException("The exchange rate has changed. Please check the new rate and try again");
        }
        BigDecimal result = converted(amount, info.rate());
        AccountsModel fromAccount = accountsServices.checkBalance(userId, source, amount);

        TransactionModel draft = new TransactionModel();
        draft.setIdempotencyKey(IdempotencyKeys.scoped(userId, clientKey));
        draft.setInternalReferenceId(Utils.getRandomId("CNV-"));
        draft.setTransactionType(Datatypes.TransactionType.CURRENCY_CONVERSION);
        draft.setAmount(amount);
        draft.setSourceCurrencyCode(source);
        draft.setDestinationCurrencyCode(target);
        draft.setDestinationAmount(result);
        draft.setExchangeRate(info.rate());
        draft.setRateId(info.rateId());
        draft.setPurpose("Currency conversion " + source + " to " + target);
        String name = user.getFirstName() + " " + user.getLastName();
        draft.setSenderId(userId);
        draft.setSenderName(name);
        draft.setReceiverId(userId);
        draft.setReceiverName(name);

        TransactionModel done;
        try {
            // The money movement and the conversion record are saved together or not at all
            done = transactionTemplate.execute(status -> {
                AccountsModel toAccount = accountsServices.getOrCreateAccount(user, target);
                draft.setDestinationIdentifier(toAccount.getZentag());
                TransactionModel moved =
                        ledgerOperations.transferBetweenAccounts(draft, fromAccount.getId(), toAccount.getId());
                ConversionModel row = new ConversionModel();
                row.setUserId(userId);
                row.setFromCurrencyCode(source);
                row.setToCurrencyCode(target);
                row.setFromAmount(amount);
                row.setToAmount(result);
                row.setRate(info.rate());
                conversionRepository.save(row);
                return moved;
            });
        } catch (DataIntegrityViolationException e) {
            // The same request arrived twice at the same moment
            return transactionsServices.findByIdempotencyKey(userId, clientKey)
                    .map(txn -> replay(txn, from, to, request.amount()))
                    .orElseThrow(() -> e);
        }
        return response(done);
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
                && earlier.getAmount().compareTo(amount) == 0;
        if (!same) {
            throw new IllegalArgumentException("This idempotency key was already used for a different payment");
        }
        return response(earlier);
    }

    private static ConvertResponseDTO response(TransactionModel t) {
        return new ConvertResponseDTO(t.getDestinationAmount(), t.getExchangeRate(), t.getSourceCurrencyCode(),
                t.getDestinationCurrencyCode(), t.getAmount(), t.getId());
    }

    private static void requireDifferent(String from, String to) {
        if (from.equalsIgnoreCase(to)) {
            throw new IllegalArgumentException("Choose two different currencies");
        }
    }

    private static BigDecimal converted(BigDecimal amount, BigDecimal rate) {
        BigDecimal result = amount.multiply(rate).setScale(2, RoundingMode.HALF_UP);
        if (result.signum() <= 0) {
            throw new IllegalArgumentException("This amount is too small to convert");
        }
        return result;
    }

    // The app may have been shown the rate with six decimals, as in GET /rates
    private static boolean sameRate(BigDecimal shown, BigDecimal current) {
        return shown.compareTo(current) == 0
                || shown.compareTo(current.setScale(Math.max(shown.scale(), 6), RoundingMode.HALF_UP)) == 0;
    }
}
