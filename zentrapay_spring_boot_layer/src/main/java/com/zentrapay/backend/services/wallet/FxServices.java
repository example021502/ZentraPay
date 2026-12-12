package com.zentrapay.backend.services.wallet;

import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Locale;
import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class FxServices {

    /// ======= FX CONVERSION RECORD ================
    // Comment: Immutable response structure holding the resolved FX rate, quote/rate ID, and converted target amount
    public record FxConversionResult(
            BigDecimal exchangeRate,
            UUID rateId,
            BigDecimal convertedAmount
    ) {
    }

    /// ===================================================
    /// ======= APPLYING FX RATES ================
    /// ===================================================
    // Comment: Resolves the exchange rate (with optional basis-point markup) and converts amount between currencies
    public FxConversionResult resolveFxConversion(
            BigDecimal amount,
            String sourceCurrency,
            String targetCurrency,
            int fxMarkupBps
    ) {
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Amount for FX conversion must be greater than zero.");
        }

        String normalizedSource = normalizeCurrencyCode(sourceCurrency);
        String normalizedTarget = normalizeCurrencyCode(targetCurrency);

        // Comment: Return 1:1 rate when source and target currencies match so no FX conversion is applied
        if (normalizedSource.equals(normalizedTarget)) {
            return new FxConversionResult(
                    BigDecimal.ONE.setScale(6, RoundingMode.HALF_UP),
                    null,
                    Utils.money(amount)
            );
        }

        // Comment: Fetch active base FX rate from your FX repository/rate provider
        // Comment: Replace fetchBaseRate(...) with your FxRateRepository / FX quote lookup
        BigDecimal baseRate = fetchBaseRate(normalizedSource, normalizedTarget);
        UUID rateId = UUID.randomUUID();

        // Comment: Convert basis points (100 bps = 1.00% = 0.01) into a multiplicative spread factor
        BigDecimal markupFactor = BigDecimal.ONE.add(
                BigDecimal.valueOf(fxMarkupBps)
                        .divide(BigDecimal.valueOf(10_000), 8, RoundingMode.HALF_UP)
        );

        // Comment: Apply spread/markup to base rate and compute rounded target amount
        BigDecimal effectiveRate = baseRate.multiply(markupFactor).setScale(6, RoundingMode.HALF_UP);
        BigDecimal convertedAmount = Utils.money(amount.multiply(effectiveRate));

        return new FxConversionResult(effectiveRate, rateId, convertedAmount);
    }

    // Comment: Retrieves the base rate for a currency pair (wire to your FX rate table or live rate service)
    private BigDecimal fetchBaseRate(String sourceCurrency, String targetCurrency) {
        if ("GHS".equals(sourceCurrency) && "USD".equals(targetCurrency)) {
            return new BigDecimal("0.065000");
        }
        if ("USD".equals(sourceCurrency) && "GHS".equals(targetCurrency)) {
            return new BigDecimal("15.384615");
        }
        throw new IllegalStateException("Unsupported FX pair: " + sourceCurrency + " -> " + targetCurrency);
    }

    // Comment: Normalizes ISO currency codes to uppercase trimmed strings
    private String normalizeCurrencyCode(String currencyCode) {
        if (currencyCode == null || currencyCode.isBlank()) {
            throw new IllegalArgumentException("Currency code must not be blank.");
        }
        return currencyCode.trim().toUpperCase(Locale.ROOT);
    }

}
