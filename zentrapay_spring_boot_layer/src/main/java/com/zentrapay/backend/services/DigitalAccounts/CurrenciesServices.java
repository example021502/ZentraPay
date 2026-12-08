package com.zentrapay.backend.services.DigitalAccounts;

import com.zentrapay.backend.dto.accounts.SupportedCurrencies;
import com.zentrapay.backend.entity.CurrenciesModel;
import com.zentrapay.backend.repository.CurrenciesRepository;
import com.zentrapay.backend.services.common.CurrencyUtil;
import com.zentrapay.backend.services.common.Money;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Arrays;
import java.util.Collection;
import java.util.List;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class CurrenciesServices {

    private final CurrenciesRepository currencies;

    public List<SupportedCurrencies> getCurrencies() {
        return getCurrenciesExcept(List.of());
    }

    // Active currencies that are not in the given list
    public List<SupportedCurrencies> getCurrenciesExcept(Collection<String> codes) {
        return currencies.findByActiveTrueOrderByCode().stream()
                .filter(c -> codes.stream().noneMatch(code -> code.equalsIgnoreCase(c.getCode())))
                .map(c -> new SupportedCurrencies(c.getCode(), c.getCurrencyName()))
                .toList();
    }

    public List<String> getCurrenciesCodes() {
        return currencies.findByActiveTrueOrderByCode().stream()
                .map(CurrenciesModel::getCode)
                .toList();
    }

    // Returns the normalised code of a currency the platform supports
    public String requireSupportedCurrency(String currencyCode) {
        String code = Money.code(currencyCode);
        return currencies.findByCodeIgnoreCase(code)
                .filter(CurrenciesModel::isActive)
                .map(CurrenciesModel::getCode)
                .orElseThrow(() -> new IllegalArgumentException("The currency " + code + " is not supported"));
    }

    // The national currency of a country: what national payments there are made in
    public String localCurrency(String countryCode) {
        if (countryCode == null || countryCode.isBlank()) {
            throw new IllegalArgumentException("Country code is required");
        }
        String country = countryCode.trim();
        // countryCode holds one code, or a comma separated list for shared currencies such as XOF
        return currencies.findByActiveTrueOrderByCode().stream()
                .filter(c -> c.getCountryCode() != null && Arrays.stream(c.getCountryCode().split(","))
                        .anyMatch(code -> code.trim().equalsIgnoreCase(country)))
                .map(CurrenciesModel::getCode)
                .findFirst()
                .orElseGet(() -> requireSupportedCurrency(CurrencyUtil.getCurrencyCode(country)));
    }
}
