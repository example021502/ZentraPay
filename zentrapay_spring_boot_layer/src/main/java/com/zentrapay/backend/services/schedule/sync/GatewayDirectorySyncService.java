package com.zentrapay.backend.services.schedule.sync;

import com.zentrapay.backend.dto.schedules.FlutterwaveBankResponseDTO;
import com.zentrapay.backend.dto.schedules.OnafriqBankResponseDTO;
import com.zentrapay.backend.dto.schedules.PaystackBankResponseDTO;
import com.zentrapay.backend.entity.CountriesModel;
import com.zentrapay.backend.entity.CurrenciesModel;
import com.zentrapay.backend.repository.CountriesRepository;
import com.zentrapay.backend.repository.CurrenciesRepository;
import com.zentrapay.backend.services.common.CurrencyUtil;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.region.CurrencyCatalog;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.util.Arrays;
import java.util.Locale;
import java.util.Map;

/**
 * Keeps the {@code countries} and {@code currencies} tables - where ZentraPay can move money, and in what -
 * filled from what the connected gateways report as supported.
 * <p>
 * A gateway answering a bank-list request for a country proves it supports that country. The first one in the
 * order Paystack, Flutterwave, Onafriq is recorded on the row. Names, dial codes and the switch-off flag of a
 * row already in the table are never overwritten.
 */
@Service
@Slf4j
@RequiredArgsConstructor
public class GatewayDirectorySyncService {

    // Short timeouts: this runs at startup, a slow gateway must not hold the app back
    private final RestTemplate restTemplate = buildRestTemplate();
    private final CountriesRepository countriesRepository;
    private final CurrenciesRepository currenciesRepository;

    @Value("${paystack.base-url}")
    String paystackBaseUrl;

    @Value("${paystack.secret-key}")
    String paystackSk;

    @Value("${flutterwave.base-url}")
    String flutterwaveBaseUrl;

    @Value("${flutterwave.secret-key}")
    String flutterwaveSk;

    @Value("${onafriq.base-url}")
    String onafriqBaseUrl;

    @Value("${onafriq.secret-key}")
    String onafriqSk;

    // Countries to probe; configurable so coverage can grow without a redeploy
    @Value("${app.gateway.countries:GH,NG,KE,TZ,UG,RW,ZA,CI,SN,CM}")
    String configuredCountries;

    // Display names and dial codes for a country that is not in the table yet
    private static final Map<String, CountryMeta> COUNTRY_META = Map.of(
            "GH", new CountryMeta("Ghana", "+233"),
            "NG", new CountryMeta("Nigeria", "+234"),
            "KE", new CountryMeta("Kenya", "+254"),
            "TZ", new CountryMeta("Tanzania", "+255"),
            "UG", new CountryMeta("Uganda", "+256"),
            "RW", new CountryMeta("Rwanda", "+250"),
            "ZA", new CountryMeta("South Africa", "+27"),
            "CI", new CountryMeta("Ivory Coast", "+225"),
            "SN", new CountryMeta("Senegal", "+221"),
            "CM", new CountryMeta("Cameroon", "+237"));

    private static RestTemplate buildRestTemplate() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(5000);
        factory.setReadTimeout(10000);
        return new RestTemplate(factory);
    }

    // Run by the scheduler at startup and once a day
    public void refreshGatewayDirectory() {
        int refreshed = 0;
        for (String raw : configuredCountries.split(",")) {
            String code = raw.trim().toUpperCase(Locale.ROOT);
            if (code.isEmpty()) {
                continue;
            }
            // With no gateway reachable the country is still added, so registration works until the next run
            upsertCountry(code, supportingGateway(code));
            upsertCurrency(code);
            refreshed++;
        }
        log.info("Gateway directory refreshed: {} countries", refreshed);
    }

    private Datatypes.Gateway supportingGateway(String country) {
        if (probe(paystackBaseUrl + "/bank?country=" + country, paystackSk, PaystackBankResponseDTO.class,
                body -> Boolean.TRUE.equals(body.status()))) {
            return Datatypes.Gateway.PAYSTACK;
        }
        if (probe(flutterwaveBaseUrl + "/banks/" + country, flutterwaveSk, FlutterwaveBankResponseDTO.class,
                body -> "success".equalsIgnoreCase(body.status()))) {
            return Datatypes.Gateway.FLUTTERWAVE;
        }
        if (probe(onafriqBaseUrl + "/api/financial-institutions?country=" + country, onafriqSk,
                OnafriqBankResponseDTO.class, body -> body.results() != null)) {
            return Datatypes.Gateway.ONAFRIQ;
        }
        return null;
    }

    private <T> boolean probe(String url, String key, Class<T> type, java.util.function.Predicate<T> supported) {
        HttpHeaders headers = new HttpHeaders();
        headers.set("Authorization", "Bearer " + key);
        headers.set("Accept", "application/json");
        try {
            ResponseEntity<T> response = restTemplate.exchange(url, HttpMethod.GET, new HttpEntity<>(headers), type);
            return response.getBody() != null && supported.test(response.getBody());
        } catch (Exception e) {
            log.warn("Gateway probe failed ({}): {}", url, e.getMessage());
            return false;
        }
    }

    private void upsertCountry(String code, Datatypes.Gateway gateway) {
        CountriesModel row = countriesRepository.findById(code).orElse(null);
        if (row == null) {
            CountryMeta meta = COUNTRY_META.get(code);
            row = new CountriesModel();
            row.setCode(code);
            row.setName(meta != null ? meta.name() : Locale.of("", code).getDisplayCountry(Locale.ENGLISH));
            row.setDialCode(meta != null ? meta.dialCode() : null);
            row.setActive(true);
        } else if (gateway == null || gateway == row.getGateway()) {
            return;
        }
        if (gateway != null) {
            row.setGateway(gateway);
        }
        countriesRepository.save(row);
    }

    // A country's national currency must exist, and list the country, before anyone there can open an account
    private void upsertCurrency(String country) {
        boolean listed = currenciesRepository.findByActiveTrueOrderByCode().stream()
                .anyMatch(c -> lists(c, country));
        if (listed) {
            return;
        }
        String code;
        try {
            code = CurrencyUtil.getCurrencyCode(country);
        } catch (IllegalArgumentException unknown) {
            log.warn("No currency is known for the country {}", country);
            return;
        }
        CurrenciesModel currency = currenciesRepository.findById(code).orElse(null);
        if (currency == null) {
            currency = new CurrenciesModel();
            currency.setCode(code);
            currency.setCurrencyName(CurrencyCatalog.name(code));
            currency.setCountryCode(country);
            currency.setActive(true);
        } else if (!lists(currency, country)) {
            String countries = currency.getCountryCode() == null || currency.getCountryCode().isBlank()
                    ? country : currency.getCountryCode() + "," + country;
            if (countries.length() > 80) {
                return;
            }
            currency.setCountryCode(countries);
        } else {
            return;
        }
        currenciesRepository.save(currency);
    }

    private static boolean lists(CurrenciesModel currency, String country) {
        return currency.getCountryCode() != null && Arrays.stream(currency.getCountryCode().split(","))
                .anyMatch(c -> c.trim().equalsIgnoreCase(country));
    }

    private record CountryMeta(String name, String dialCode) {
    }
}
