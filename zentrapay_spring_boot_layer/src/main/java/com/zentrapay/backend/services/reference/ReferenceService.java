package com.zentrapay.backend.services.reference;

import com.zentrapay.backend.dto.reference.BankDTO;
import com.zentrapay.backend.dto.reference.CountryDTO;
import com.zentrapay.backend.dto.reference.CurrencyDTO;
import com.zentrapay.backend.dto.reference.ProviderCategoryDTO;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.CountriesModel;
import com.zentrapay.backend.entity.CurrenciesModel;
import com.zentrapay.backend.repository.BanksRepository;
import com.zentrapay.backend.repository.CurrenciesRepository;
import com.zentrapay.backend.services.CountriesServices;
import com.zentrapay.backend.services.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.region.CurrencyCatalog;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Arrays;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.MissingResourceException;

/**
 * Read-only reference data: countries, currencies, bill categories and the bank catalogue.
 * All public, all "load once" on the client.
 */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class ReferenceService {

    private final CountriesServices countriesServices;
    private final CurrenciesServices currenciesServices;
    private final CurrenciesRepository currenciesRepository;
    private final BanksRepository banksRepository;

    public List<CountryDTO> getCountries() {
        return countriesServices.activeCountries().stream()
                .map(c -> new CountryDTO(
                        c.getCode(),
                        iso3(c.getCode()),
                        c.getName(),
                        c.getDialCode(),
                        defaultCurrency(c),
                        null))
                .toList();
    }

    public List<CurrencyDTO> getCurrencies() {
        return currenciesRepository.findByActiveTrueOrderByCode().stream()
                .map(c -> new CurrencyDTO(
                        c.getCode(),
                        c.getCurrencyName(),
                        CurrencyCatalog.symbol(c.getCode()),
                        false,
                        CurrencyCatalog.decimals(c.getCode()),
                        countriesOf(c)))
                .toList();
    }

    public List<ProviderCategoryDTO> getProviderCategories() {
        return Arrays.stream(Datatypes.ProviderCategory.values())
                .map(c -> new ProviderCategoryDTO(c.name(), c.getDisplayName()))
                .toList();
    }

    /**
     * Bank catalogue for the bank pickers.
     *
     * @param query   optional case-insensitive filter on name or code
     * @param country optional ISO country filter (e.g. {@code "GH"})
     * @return active banks ordered by name, each listed once even when several gateways carry it
     */
    public List<BankDTO> getBanks(String query, String country) {
        String filter = query == null ? "" : query.trim().toLowerCase(Locale.ROOT);
        List<BanksModel> source = country == null || country.isBlank()
                ? banksRepository.findAll()
                : banksRepository.findByCountryCodeIgnoreCaseOrderByName(country.trim());

        Map<String, BanksModel> unique = new LinkedHashMap<>();
        source.stream()
                .filter(b -> b.getActive() == Datatypes.AccountStatus.ACTIVE)
                .filter(b -> filter.isEmpty() || contains(b.getName(), filter) || contains(b.getCode(), filter))
                // Paystack first: it is the gateway national payouts try first
                .sorted(Comparator.comparing((BanksModel b) -> b.getName().toLowerCase(Locale.ROOT))
                        .thenComparing(b -> b.getGateway() == Datatypes.Gateway.PAYSTACK ? 0 : 1))
                .forEach(b -> unique.putIfAbsent(
                        (b.getCountryCode() + "|" + b.getName()).toLowerCase(Locale.ROOT), b));

        return unique.values().stream()
                .map(b -> new BankDTO(
                        b.getId(),
                        b.getCode(),
                        b.getName(),
                        b.getGateway() == null ? null : b.getGateway().name(),
                        b.getCurrencyCode(),
                        b.getCountryCode(),
                        b.getCountry(),
                        b.getSwiftBic(),
                        b.getRoutingNumber(),
                        b.getType()))
                .toList();
    }

    private String defaultCurrency(CountriesModel country) {
        try {
            return currenciesServices.localCurrency(country.getCode());
        } catch (IllegalArgumentException unsupported) {
            return "";
        }
    }

    // currencies.country_code holds one code, or a comma separated list for shared currencies such as XOF
    private static List<String> countriesOf(CurrenciesModel currency) {
        if (currency.getCountryCode() == null) {
            return List.of();
        }
        return Arrays.stream(currency.getCountryCode().split(","))
                .map(String::trim)
                .filter(code -> !code.isEmpty())
                .toList();
    }

    private static String iso3(String code) {
        try {
            return Locale.of("", code).getISO3Country();
        } catch (MissingResourceException unknown) {
            return "";
        }
    }

    private static boolean contains(String value, String needle) {
        return value != null && value.toLowerCase(Locale.ROOT).contains(needle);
    }
}
