package com.zentrapay.backend.service.fx;

import com.zentrapay.backend.entity.ExchangeRateModel;
import com.zentrapay.backend.repository.ExchangeRatesRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.Optional;
import java.util.UUID;

/**
 * The one place that turns "GHS -> NGN" into a rate and an amount, so the converter and
 * remittances can never disagree.
 *
 * <p>Rates come from the {@code exchange_rates} table (latest row per pair).
 * A pair is resolved in this order: direct row, inverse of the opposite row,
 * then triangulation through USD.
 */
@Service
@RequiredArgsConstructor
public class ExchangeRateService {

    private static final String PIVOT = "USD";

    private final ExchangeRatesRepository exchangeRatesRepository;

    /**
     * @param rate        multiply a {@code from} amount by this to get a {@code to} amount
     * @param rateId      the stored row used; empty when the rate was inverted or went through USD
     * @param effectiveAt when the rate was published (the older of the two when it went through USD)
     */
    public record RateInfo(BigDecimal rate, UUID rateId, LocalDateTime effectiveAt) {
    }

    public RateInfo current(String from, String to) {
        if (from.equalsIgnoreCase(to)) {
            return new RateInfo(BigDecimal.ONE, null, null);
        }
        Optional<RateInfo> pair = pair(from, to);
        if (pair.isPresent()) {
            return pair.get();
        }
        Optional<RateInfo> fromToPivot = pair(from, PIVOT);
        Optional<RateInfo> pivotToTarget = pair(PIVOT, to);
        if (fromToPivot.isPresent() && pivotToTarget.isPresent()) {
            BigDecimal rate = fromToPivot.get().rate().multiply(pivotToTarget.get().rate())
                    .setScale(10, RoundingMode.HALF_UP);
            LocalDateTime first = fromToPivot.get().effectiveAt();
            LocalDateTime second = pivotToTarget.get().effectiveAt();
            return new RateInfo(rate, null, first.isBefore(second) ? first : second);
        }
        throw new IllegalArgumentException("No exchange rate available for " + from.toUpperCase()
                + " to " + to.toUpperCase() + " at the moment. Please try again later");
    }

    public BigDecimal rate(String from, String to) {
        return current(from, to).rate();
    }

    /** Converts an amount, rounded to 2 decimals (money is never kept with more). */
    public BigDecimal convert(BigDecimal amount, String from, String to) {
        return amount.multiply(rate(from, to)).setScale(2, RoundingMode.HALF_UP);
    }

    // The stored direct rate, or the inverse of the opposite one
    private Optional<RateInfo> pair(String from, String to) {
        Optional<ExchangeRateModel> direct = latest(from, to);
        if (direct.isPresent()) {
            ExchangeRateModel row = direct.get();
            return Optional.of(new RateInfo(row.getRate(), row.getId(), row.getEffectiveAt()));
        }
        return latest(to, from)
                .filter(row -> row.getRate().signum() != 0)
                .map(row -> new RateInfo(BigDecimal.ONE.divide(row.getRate(), 10, RoundingMode.HALF_UP),
                        null, row.getEffectiveAt()));
    }

    private Optional<ExchangeRateModel> latest(String base, String quote) {
        return exchangeRatesRepository
                .findFirstByBaseCurrencyCodeIgnoreCaseAndQuoteCurrencyCodeIgnoreCaseOrderByEffectiveAtDesc(base, quote);
    }
}
