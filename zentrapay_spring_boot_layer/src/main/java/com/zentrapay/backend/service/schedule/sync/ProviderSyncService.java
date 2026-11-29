package com.zentrapay.backend.service.schedule.sync;

import com.zentrapay.backend.service.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.gateway.GatewayServices;
import lombok.extern.slf4j.Slf4j;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.BillProviderModel;
import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import com.zentrapay.backend.repository.BanksRepository;
import com.zentrapay.backend.repository.BillProviderRepository;
import com.zentrapay.backend.repository.MobileMoneyRepository;
import com.zentrapay.backend.dto.schedules.FlutterwaveBankResponseDTO;
import com.zentrapay.backend.dto.schedules.FlutterwaveBillCategoryResponseDTO;
import com.zentrapay.backend.dto.schedules.OnafriqBankResponseDTO;
import com.zentrapay.backend.dto.schedules.PaystackBankResponseDTO;
import com.zentrapay.backend.service.schedule.mapper.FlutterwaveBankMapper;
import com.zentrapay.backend.service.schedule.mapper.FlutterwaveBillProviderMapper;
import com.zentrapay.backend.service.schedule.mapper.FlutterwaveMobileMoneyMapper;
import com.zentrapay.backend.service.schedule.mapper.OnafriqBankMapper;
import com.zentrapay.backend.service.schedule.mapper.PaystackBankMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Service;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestTemplate;

import java.util.Locale;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

// Comment: Marks this class as a service layer component for business logic execution
@Slf4j
@Service
@RequiredArgsConstructor
public class ProviderSyncService {

    // Timeouts: a hung gateway must not freeze the whole scheduled run
    private final RestTemplate restTemplate = buildRestTemplate();
    private final BanksRepository banksRepository;
    private final BillProviderRepository billProviderRepository;
    private final MobileMoneyRepository mobileMoneyRepository;
    private final GatewayServices gatewayServices;
    private final CurrenciesServices currenciesServices;

    // Comment: Injecting our unified gateway mappers
    private final PaystackBankMapper paystackBankMapper;
    private final FlutterwaveBankMapper flutterwaveBankMapper;
    private final OnafriqBankMapper onafriqBankMapper;
    private final FlutterwaveBillProviderMapper flutterwaveBillProviderMapper;
    private final FlutterwaveMobileMoneyMapper flutterwaveMobileMoneyMapper;

    // Comment: Injecting base configuration URLs and secret keys from application properties
    @Value("${paystack.base-url}")
    String paystackBaseUrl;

    @Value("${flutterwave.base-url}")
    String flutterwaveBaseUrl;

    @Value("${onafriq.base-url}")
    String onafriqBaseUrl;

    @Value("${paystack.secret-key}")
    String paystackSk;

    @Value("${flutterwave.secret-key}")
    String flutterwaveSk;

    @Value("${onafriq.secret-key}")
    String onafriqSk;

    private static RestTemplate buildRestTemplate() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(8000);
        factory.setReadTimeout(20000);
        return new RestTemplate(factory);
    }

    // Comment: Orchestrates fetching data from each specific provider per country in the list
    public void syncAllProvidersData(List<String> countryCodes) {
        for (String countryCode : countryCodes) {
            log.info("--------------------------------------------------");
            log.info("Starting data sync loop for country code: " + countryCode);

            fetchAndSaveBanks(countryCode);
            fetchAndSaveBillProviders(countryCode);
            fetchAndSaveMobileMoneyNetworks(countryCode);
        }
    }

    // Comment: Fetches banks across Paystack, Flutterwave, and Onafriq for a given country and saves them
    private void fetchAndSaveBanks(String countryCode) {
        // Comment: 1. FETCHING AND PARSING BANKS FROM PAYSTACK
        // Paystack's `country` filter wants the country NAME ("ghana"). Given an ISO code ("GH") it answers
        // "success" with ZERO banks, which used to leave only the placeholder seed rows (fake codes such as
        // GH_GCB) in the catalogue, so no bank transfer could ever be verified or sent.
        String paystackCountry = paystackCountryName(countryCode);
        if (paystackCountry == null) {
            log.info("Paystack does not list banks for [" + countryCode + "]; skipping it.");
        } else {
            String paystackUrl = paystackBaseUrl + "/bank?country=" + paystackCountry;
            HttpHeaders paystackHeaders = new HttpHeaders();
            paystackHeaders.set("Authorization", "Bearer " + paystackSk);

            try {
                ResponseEntity<PaystackBankResponseDTO> response = restTemplate.exchange(
                        paystackUrl, HttpMethod.GET, new HttpEntity<>(paystackHeaders), PaystackBankResponseDTO.class
                );

                if (response.getBody() != null && Boolean.TRUE.equals(response.getBody().status())) {
                    List<BanksModel> banks = paystackBankMapper.mapToEntities(response.getBody(), countryCode);
                    persistBanks(banks);
                    // Only retire older rows when Paystack really returned a list (an empty one is ignored)
                    deactivateMissingBanks(Datatypes.Gateway.PAYSTACK, countryCode, banks);
                    log.info("Paystack Banks Response [" + countryCode + "]: Success. Upserted " + banks.size() + " banks.");
                }
            } catch (Exception e) {
                log.error("Failed to fetch Paystack banks for [" + countryCode + "]: " + e.getMessage());
            }
        }

        // Comment: 2. FETCHING AND PARSING BANKS FROM FLUTTERWAVE
        String flutterWaveUrl = flutterwaveBaseUrl + "/banks/" + countryCode;
        HttpHeaders flutterwaveHeaders = new HttpHeaders();
        flutterwaveHeaders.set("Authorization", "Bearer " + flutterwaveSk);

        try {
            ResponseEntity<FlutterwaveBankResponseDTO> response = restTemplate.exchange(
                    flutterWaveUrl, HttpMethod.GET, new HttpEntity<>(flutterwaveHeaders), FlutterwaveBankResponseDTO.class
            );

            if (response.getBody() != null && "success".equalsIgnoreCase(response.getBody().status())) {
                List<BanksModel> banks = flutterwaveBankMapper.mapToEntities(response.getBody(), countryCode);
                persistBanks(banks);
                deactivateMissingBanks(Datatypes.Gateway.FLUTTERWAVE, countryCode, banks);
                log.info("Flutterwave Banks Response [" + countryCode + "]: Success. Upserted " + banks.size() + " banks.");
            }
        } catch (Exception e) {
            log.error("Failed to fetch Flutterwave banks for [" + countryCode + "]: " + e.getMessage());
        }

        // Comment: 3. FETCHING AND PARSING BANKS FROM ONAFRIQ
        String onAfriqUrl = onafriqBaseUrl + "/api/financial-institutions?country=" + countryCode;
        HttpHeaders onafriqHeaders = new HttpHeaders();
        onafriqHeaders.set("Authorization", "Bearer " + onafriqSk);
        onafriqHeaders.set("Accept", "application/json");

        try {
            ResponseEntity<OnafriqBankResponseDTO> response = restTemplate.exchange(
                    onAfriqUrl, HttpMethod.GET, new HttpEntity<>(onafriqHeaders), OnafriqBankResponseDTO.class
            );

            if (response.getBody() != null) {
                List<BanksModel> banks = onafriqBankMapper.mapToEntities(response.getBody(), countryCode);
                persistBanks(banks);
                deactivateMissingBanks(Datatypes.Gateway.ONAFRIQ, countryCode, banks);
                log.info("Onafriq Institutions Response [" + countryCode + "]: Success. Upserted " + banks.size() + " institutions.");
            }
        } catch (Exception e) {
            log.error("Failed to fetch Onafriq institutions for [" + countryCode + "]: " + e.getMessage());
        }
    }

    // The countries Paystack serves (GET /country), by the name its bank list filter expects
    private static final java.util.Map<String, String> PAYSTACK_COUNTRIES = java.util.Map.of(
            "GH", "ghana",
            "NG", "nigeria",
            "KE", "kenya",
            "ZA", "south africa",
            "CI", "cote d'ivoire",
            "RW", "rwanda",
            "EG", "egypt");

    /**
     * The name Paystack uses for this country, or null when Paystack does not operate there.
     */
    static String paystackCountryName(String countryCode) {
        return countryCode == null ? null : PAYSTACK_COUNTRIES.get(countryCode.trim().toUpperCase());
    }

    // Comment: Fetches bill providers exclusively from Flutterwave as Paystack doesn't support this
    private void fetchAndSaveBillProviders(String countryCode) {
        log.info("Fetching bill categories & providers from Flutterwave for [" + countryCode + "]...");

        String url = flutterwaveBaseUrl + "/bill-categories?country=" + countryCode;
        HttpHeaders headers = new HttpHeaders();
        headers.set("Authorization", "Bearer " + flutterwaveSk);

        try {
            ResponseEntity<FlutterwaveBillCategoryResponseDTO> response = restTemplate.exchange(
                    url, HttpMethod.GET, new HttpEntity<>(headers), FlutterwaveBillCategoryResponseDTO.class
            );

            if (response.getBody() != null && "success".equalsIgnoreCase(response.getBody().status())
                    && response.getBody().data() != null) {
                List<BillProviderModel> providers =
                        flutterwaveBillProviderMapper.mapToEntities(response.getBody(), countryCode);
                persistBillProviders(providers);
                deactivateMissingBillProviders(Datatypes.Gateway.FLUTTERWAVE, countryCode, providers);
                log.info("Flutterwave Bill Categories Response [" + countryCode + "]: Success. Upserted "
                        + providers.size() + " bill providers.");
            } else {
                log.error("Flutterwave Bill Categories Response [" + countryCode + "]: returned no data.");
            }
        } catch (Exception e) {
            log.error("Failed to fetch bill providers from Flutterwave for [" + countryCode + "]: " + e.getMessage());
        }
    }

    // Comment: Fetches mobile money networks from every gateway that lists them
    private void fetchAndSaveMobileMoneyNetworks(String countryCode) {
        fetchFlutterwaveMobileMoney(countryCode);
        fetchPaystackMobileMoney(countryCode);
    }

    private void fetchFlutterwaveMobileMoney(String countryCode) {
        log.info("Fetching mobile money operators from Flutterwave for [" + countryCode + "]...");

        String url = flutterwaveBaseUrl + "/bill-categories?category=momo&country=" + countryCode;
        HttpHeaders headers = new HttpHeaders();
        headers.set("Authorization", "Bearer " + flutterwaveSk);

        try {
            ResponseEntity<FlutterwaveBillCategoryResponseDTO> response = restTemplate.exchange(
                    url, HttpMethod.GET, new HttpEntity<>(headers), FlutterwaveBillCategoryResponseDTO.class
            );

            if (response.getBody() != null && "success".equalsIgnoreCase(response.getBody().status())
                    && response.getBody().data() != null) {
                List<MobileMoneyProvidersModel> providers =
                        flutterwaveMobileMoneyMapper.mapToEntities(response.getBody(), countryCode);
                persistMobileMoneyNetworks(providers, countryCode, Datatypes.Gateway.FLUTTERWAVE);
                log.info("Flutterwave Mobile Money Response [" + countryCode + "]: Success. Upserted "
                        + providers.size() + " networks.");
            } else {
                log.error("Flutterwave Mobile Money Response [" + countryCode + "]: returned no data.");
            }
        } catch (Exception e) {
            log.error("Failed to fetch mobile money networks from Flutterwave for [" + countryCode + "]: " + e.getMessage());
        }
    }

    // Paystack lists its mobile-money operators as "banks" of type mobile_money, per currency
    private void fetchPaystackMobileMoney(String countryCode) {
        String currency;
        try {
            currency = currenciesServices.localCurrency(countryCode);
        } catch (IllegalArgumentException unsupported) {
            return;
        }
        log.info("Fetching mobile money operators from Paystack for [" + countryCode + "/" + currency + "]...");

        String url = paystackBaseUrl + "/bank?currency=" + currency + "&type=mobile_money";
        HttpHeaders headers = new HttpHeaders();
        headers.set("Authorization", "Bearer " + paystackSk);

        try {
            ResponseEntity<PaystackBankResponseDTO> response = restTemplate.exchange(
                    url, HttpMethod.GET, new HttpEntity<>(headers), PaystackBankResponseDTO.class
            );
            if (response.getBody() == null || !Boolean.TRUE.equals(response.getBody().status())
                    || response.getBody().data() == null) {
                return;
            }
            List<MobileMoneyProvidersModel> providers = response.getBody().data().stream()
                    .filter(item -> item.code() != null && !item.code().isBlank() && item.name() != null)
                    .filter(item -> !Boolean.FALSE.equals(item.active()))
                    .map(item -> {
                        MobileMoneyProvidersModel provider = new MobileMoneyProvidersModel();
                        provider.setName(item.name().trim());
                        provider.setCode(item.code().trim());
                        provider.setCountryCode(countryCode.toUpperCase());
                        provider.setActive(Boolean.TRUE);
                        return provider;
                    })
                    .toList();
            persistMobileMoneyNetworks(providers, countryCode, Datatypes.Gateway.PAYSTACK);
            log.info("Paystack Mobile Money Response [" + countryCode + "]: Success. Upserted "
                    + providers.size() + " networks.");
        } catch (Exception e) {
            log.error("Failed to fetch mobile money networks from Paystack for [" + countryCode + "]: " + e.getMessage());
        }
    }

    // ------------------------------------------------------------------
    // Upserts: every run is idempotent. Rows are matched by their gateway key and updated in place.
    // ------------------------------------------------------------------

    private void persistBanks(List<BanksModel> banks) {
        for (BanksModel bank : banks) {
            banksRepository.findFirstByCodeIgnoreCaseAndGatewayAndCountryCodeIgnoreCase(
                            bank.getCode(), bank.getGateway(), bank.getCountryCode())
                    .ifPresentOrElse(existing -> {
                        // The id stays; only the catalogue fields are refreshed
                        existing.setName(bank.getName());
                        existing.setType(bank.getType());
                        existing.setIban(bank.getIban());
                        existing.setRoutingNumber(bank.getRoutingNumber());
                        existing.setPayWithBank(bank.getPayWithBank());
                        existing.setSwiftBic(bank.getSwiftBic());
                        existing.setCountry(bank.getCountry());
                        existing.setCurrencyCode(bank.getCurrencyCode());
                        existing.setActive(bank.getActive());
                        existing.setMaxDailyValue(bank.getMaxDailyValue());
                        existing.setMaxMonthlyValue(bank.getMaxMonthlyValue());
                        existing.setMinTxnLimit(bank.getMinTxnLimit());
                        existing.setMaxTxnLimit(bank.getMaxTxnLimit());
                        existing.setMaxWeeklyValue(bank.getMaxWeeklyValue());
                        banksRepository.save(existing);
                    }, () -> banksRepository.save(bank));
        }
    }

    private void persistBillProviders(List<BillProviderModel> providers) {
        for (BillProviderModel provider : providers) {
            billProviderRepository.findFirstByCodeAndChannelCodeAndGateway(
                            provider.getCode(), provider.getChannelCode(), provider.getGateway())
                    .ifPresentOrElse(existing -> {
                        existing.setName(provider.getName());
                        existing.setCategoryCode(provider.getCategoryCode());
                        existing.setCountryCode(provider.getCountryCode());
                        existing.setLogoUrl(provider.getLogoUrl());
                        existing.setIsCrossBorderAllowed(provider.getIsCrossBorderAllowed());
                        existing.setActive(provider.getActive());
                        existing.setFetchRequirement(provider.getFetchRequirement());
                        existing.setCustomerParamsSchema(provider.getCustomerParamsSchema());
                        billProviderRepository.save(existing);
                    }, () -> billProviderRepository.save(provider));
        }
    }

    // One row per gateway and network. Rows for the same network share a name, which is how a payout finds
    // the network's code on the failover gateway.
    private void persistMobileMoneyNetworks(List<MobileMoneyProvidersModel> providers, String countryCode,
                                            Datatypes.Gateway gateway) {
        UUID gatewayId = gatewayServices.idOf(gateway);
        if (gatewayId == null || providers.isEmpty()) {
            return;
        }
        List<MobileMoneyProvidersModel> current =
                mobileMoneyRepository.findByGatewayIdAndCountryCodeIgnoreCase(gatewayId, countryCode);
        Set<String> listed = new HashSet<>();
        for (MobileMoneyProvidersModel provider : providers) {
            // Gateways can list one code several times; only the first becomes a row
            if (!listed.add(provider.getCode().toUpperCase(Locale.ROOT))) {
                continue;
            }
            MobileMoneyProvidersModel row = current.stream()
                    .filter(c -> c.getCode().equalsIgnoreCase(provider.getCode()))
                    .findFirst()
                    .orElse(null);
            if (row == null) {
                mobileMoneyRepository.findFirstByCodeIgnoreCaseAndCountryCodeIgnoreCase(provider.getCode(), countryCode)
                        .ifPresent(sameNetwork -> provider.setName(sameNetwork.getName()));
                provider.setCountryCode(countryCode.toUpperCase(Locale.ROOT));
                provider.setGatewayId(gatewayId);
                mobileMoneyRepository.save(provider);
            } else {
                row.setActive(provider.getActive());
                mobileMoneyRepository.save(row);
            }
        }
        for (MobileMoneyProvidersModel row : current) {
            if (Boolean.TRUE.equals(row.getActive()) && !listed.contains(row.getCode().toUpperCase(Locale.ROOT))) {
                row.setActive(false);
                mobileMoneyRepository.save(row);
            }
        }
    }

    // ------------------------------------------------------------------
    // A gateway that answered but no longer lists a bank or biller switches it off, so users cannot pick
    // something it cannot pay. Rows are never deleted (past transactions point at them), and an empty
    // answer switches nothing off: it more likely means the gateway had a problem.
    // ------------------------------------------------------------------

    private void deactivateMissingBanks(Datatypes.Gateway gateway, String countryCode, List<BanksModel> fetched) {
        if (fetched.isEmpty()) {
            return;
        }
        Set<String> codes = new HashSet<>();
        fetched.forEach(b -> codes.add(b.getCode()));
        for (BanksModel existing : banksRepository.findByGatewayAndCountryCodeIgnoreCase(gateway, countryCode)) {
            if (existing.getActive() == Datatypes.AccountStatus.ACTIVE && !codes.contains(existing.getCode())) {
                existing.setActive(Datatypes.AccountStatus.SUSPENDED);
                banksRepository.save(existing);
            }
        }
    }

    private void deactivateMissingBillProviders(Datatypes.Gateway gateway, String countryCode,
                                                List<BillProviderModel> fetched) {
        if (fetched.isEmpty()) {
            return;
        }
        Set<String> keys = new HashSet<>();
        fetched.forEach(p -> keys.add(p.getCode() + "|" + p.getChannelCode()));
        for (BillProviderModel existing : billProviderRepository.findByGatewayAndCountryCodeIgnoreCase(gateway, countryCode)) {
            if (Boolean.TRUE.equals(existing.getActive())
                    && !keys.contains(existing.getCode() + "|" + existing.getChannelCode())) {
                existing.setActive(false);
                billProviderRepository.save(existing);
            }
        }
    }

}
