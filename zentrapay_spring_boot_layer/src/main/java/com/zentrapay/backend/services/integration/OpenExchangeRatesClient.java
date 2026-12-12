//package com.zentrapay.backend.services.integration;
//
//import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
//import com.fasterxml.jackson.annotation.JsonProperty;
//import com.zentrapay.backend.entity.FxRatesModel;
//import com.zentrapay.backend.services.FxRateServices;
//import lombok.RequiredArgsConstructor;
//import lombok.extern.slf4j.Slf4j;
//import org.springframework.beans.factory.annotation.Value;
//import org.springframework.http.MediaType;
//import org.springframework.stereotype.Component;
//import org.springframework.web.client.RestClient;
//
//import java.math.BigDecimal;
//import java.util.Collections;
//import java.util.Locale;
//import java.util.Map;
//
/// / Comment: Fetches latest USD-based exchange rates from Open Exchange Rates
//@Slf4j
//@Component
//@RequiredArgsConstructor
//public class OpenExchangeRatesClient {
//
//    private final RestClient restClient;
//    private final FxRateServices fxRateServices;
//
//    @Value("${OPEN_EXCHANGE_RATES_BASE_URL}")
//    String baseUrl;
//    @Value("${OPEN_EXCHANGE_RATES_APP_ID}")
//    String appId;
//
//    public LatestRatesResponse fetchLatestUsdRates() {
//        // Comment: Requests latest USD rates authenticated via app_id query parameter
//        return restClient.get()
//                .uri(uriBuilder -> uriBuilder
//                        .path("/latest.json")
//                        .queryParam("app_id", appId)
//                        .queryParam("show_alternative", true)
//                        .build())
//                .retrieve()
//                .body(LatestRatesResponse.class);
//    }
//
//    public record LatestRatesResponse(
//            String disclaimer,
//            String license,
//            long timestamp,
//            String base,
//            Map<String, BigDecimal> rates
//    ) {
//    }
//
//    // Comment: Fetches latest rates from /latest.json, filtering by quote currency when provided
//    public RatesResponseDTO fetchRates(String base, String quote) {
//        String normalizedQuote = (quote == null || quote.isBlank())
//                ? null
//                : quote.trim().toUpperCase(Locale.ROOT);
//
//        // Comment: Calls GET /latest.json?app_id=...&symbols=... (base is USD on free tier)
//        RatesResponseDTO response = restClient.get()
//                .uri(uriBuilder -> {
//                    uriBuilder.path("/latest.json")
//                            .queryParam("app_id", appId)
//                            .queryParam("show_alternative", true);
//                    if (normalizedQuote != null) {
//                        uriBuilder.queryParam("symbols", normalizedQuote);
//                    }
//                    return uriBuilder.build();
//                })
//                .accept(MediaType.APPLICATION_JSON)
//                .retrieve()
//                .body(RatesResponseDTO.class);
//
//        if (response == null || response.safeRates().isEmpty()) {
//            throw new IllegalStateException("Open Exchange Rates returned no rates for quote: " + normalizedQuote);
//        }
//
//        // Comment: Logs a warning if a non-USD base was requested on a plan that only returns USD
//        if (base != null && !base.isBlank() && !base.trim().equalsIgnoreCase(response.base())) {
//            log.warn("Requested base {} but provider returned base {}", base.toUpperCase(Locale.ROOT), response.base());
//        }
//
//        return response;
//    }
//
//    // FETCHING AND SAVING A SINGLE RATE...
//    public FxRatesModel fetchSingleRate(String base, String quote) {
//        String normalizedQuote = quote.trim().toUpperCase(Locale.ROOT);
//        RatesResponseDTO response = fetchRates(base.toUpperCase(Locale.ROOT), normalizedQuote);
//        BigDecimal rate = response.safeRates().get(normalizedQuote);
//
//        if (rate == null || rate.compareTo(BigDecimal.ZERO) <= 0) {
//            throw new IllegalStateException("Invalid or missing rate for currency: " + normalizedQuote);
//        }
//        return fxRateServices.addNewRate(base, quote, rate);
//    }
//
//    // RATE RESPONSE RECORD....
//    @JsonIgnoreProperties(ignoreUnknown = true)
//    public record RatesResponseDTO(
//            long timestamp,
//            String base,
//            @JsonProperty("rates") Map<String, BigDecimal> rates
//    ) {
//        // Comment: Prevents null pointer issues when reading the rates map
//        public Map<String, BigDecimal> safeRates() {
//            return rates != null ? rates : Collections.emptyMap();
//        }
//    }
//}