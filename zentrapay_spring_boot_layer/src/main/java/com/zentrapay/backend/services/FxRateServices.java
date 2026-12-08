package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.FxRatesModel;
import com.zentrapay.backend.repository.FxRatesRepository;
import com.zentrapay.backend.services.integration.OpenExchangeRatesClient;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.MathContext;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicReference;

// Comment: Caches USD exchange rates and provides exact BigDecimal conversions
@Service
@RequiredArgsConstructor
@Slf4j
public class FxRateServices {

    private final OpenExchangeRatesClient client;
    private final Map<String, BigDecimal> usdToCurrencyRates = new ConcurrentHashMap<>();
    private final AtomicReference<Instant> lastUpdated = new AtomicReference<>();

    private final FxRatesRepository fxRates;
    private final OpenExchangeRatesClient openExchangeRatesClient;

    // Comment: Refreshes rates every 60 minutes (adjust cadence to match your plan tier)
    @Scheduled(fixedRateString = "${zentrapay.fx.oxr.refresh-ms:3600000}")
    public void refreshRates() {
        OpenExchangeRatesClient.LatestRatesResponse response = client.fetchLatestUsdRates();
        if (response != null && response.rates() != null && !response.rates().isEmpty()) {
            usdToCurrencyRates.clear();
            usdToCurrencyRates.putAll(response.rates());
            usdToCurrencyRates.put("USD", BigDecimal.ONE);
            lastUpdated.set(Instant.ofEpochSecond(response.timestamp()));
        }
    }

    public FxRatesModel rateFor(String base, String quote) {
        if (base.isBlank() || quote.isBlank()) {
            throw new RuntimeException("Base and quote currencies are mandatory");
        }
        return fxRates.findTopByBaseIgnoreCaseAndQuoteIgnoreCaseOrderByCreatedAtDesc(base, quote)
                .orElseGet(() -> {
                    log.info("Rate for base {} and quote {} missing, defaulting to using the latest rate possible.", base, quote);
                    return openExchangeRatesClient.fetchSingleRate(base, quote);
                });
    }

    public Optional<FxRatesModel> rateFor(UUID rateId) {
        if (rateId == null) {
            throw new RuntimeException("Rate ID is missing.");
        }
        return fxRates.findById(rateId);
    }

    public BigDecimal convert(String fromCurrency, String toCurrency, BigDecimal amount) {
        String from = fromCurrency.trim().toUpperCase(Locale.ROOT);
        String to = toCurrency.trim().toUpperCase(Locale.ROOT);
        if (from.equals(to)) {
            return amount.setScale(2, RoundingMode.HALF_UP);
        }
        if (usdToCurrencyRates.isEmpty()) {
            refreshRates();
        }
        BigDecimal fromRate = usdToCurrencyRates.get(from);
        BigDecimal toRate = usdToCurrencyRates.get(to);
        if (fromRate == null || toRate == null || fromRate.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Unsupported FX pair: " + from + " -> " + to);
        }
        // Comment: Cross-rate calculation via USD base using high precision before final scale
        BigDecimal crossRate = toRate.divide(fromRate, MathContext.DECIMAL128);
        return amount.multiply(crossRate).setScale(2, RoundingMode.HALF_UP);
    }

    public FxRatesModel latestRateFor(String base, String quote) {
        return fxRates.findTopByBaseIgnoreCaseAndQuoteIgnoreCaseOrderByCreatedAtDesc(
                base,
                quote
        ).orElseGet(() -> openExchangeRatesClient.fetchSingleRate(base, quote));
    }

    @Transactional
    public FxRatesModel addNewRate(String base, String quote, BigDecimal rate) {
        FxRatesModel r = new FxRatesModel();
        r.setBase(base);
        r.setQuote(quote);
        r.setRate(rate);
        return fxRates.save(r);
    }
}