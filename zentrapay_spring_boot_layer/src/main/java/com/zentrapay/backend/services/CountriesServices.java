package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.CountriesModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.CountriesRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class CountriesServices {

    private final CountriesRepository countries;

    // The country must exist and be switched on
    public CountriesModel requireSupportCountry(String countryCode) {
        if (countryCode == null || countryCode.isBlank()) {
            throw new IllegalArgumentException("Country code is required");
        }
        String code = countryCode.trim().toUpperCase(Locale.ROOT);
        return countries.findByCodeIgnoreCase(code)
                .filter(CountriesModel::isActive)
                .orElseThrow(() -> new IllegalArgumentException("Sorry, ZentraPay is not available in " + code + " yet"));
    }

    public void verifyCountry(String countryCode) {
        if (!countries.checkExistsByCodeAndActiveTrue(countryCode)) {
            throw new RuntimeException("Country not supported.");
        }
    }

    public String countryFor(String code) {
        return countries.findByCodeIgnoreCase(code).map(CountriesModel::getName).orElseThrow(() -> new ResourceNotFoundException("Country not found in the system."));
    }

    public List<String> activeCountryCodes() {
        return activeCountries().stream().map(CountriesModel::getCode).toList();
    }

    public List<CountriesModel> activeCountries() {
        return countries.findByActiveTrueOrderByName();
    }

    public boolean sameCountry(String senderCountry, String receiverCountry) {
        return senderCountry.equalsIgnoreCase(receiverCountry);
    }
}
