package com.zentrapay.backend.service;

import com.zentrapay.backend.entity.CountriesModel;
import com.zentrapay.backend.entity.CurrenciesModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.repository.CountriesRepository;
import com.zentrapay.backend.repository.CurrenciesRepository;
import com.zentrapay.backend.service.user.UsersService;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.annotation.ReadOnlyProperty;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;

@Service
@RequiredArgsConstructor
public class CountriesServices {

    private static final Logger log = LoggerFactory.getLogger(CountriesServices.class);


    private final CountriesRepository countries;

    public void isCountrySupported(String countryCode) {
        CountriesModel c = findActiveCountry(countryCode);
        if (c == null) {
            throw new RuntimeException("Sorry, Zentrapay is not in your country (" + countryCode + ") yet.");
        }
    }

    public void requireSupportCountry(String countryCode) {
        if (!countries.existsCountryByCode(countryCode)) {
            throw new RuntimeException("Country not supported.");
        }
    }

    private CountriesModel findActiveCountry(String countryCode) {
        if (countryCode == null || countryCode.isBlank()) {
            log.info("====== Country code missing ======");
            return null;
        }
        return countries.getCountryByCodeIgnoreCase(countryCode.trim().toUpperCase(Locale.ROOT)).orElseThrow(() -> new RuntimeException("Country not supported."));
    }

    public String getCountryNameByCode(String code) {
        return countries.getCountryNameByCode(code);
    }

    public CountriesModel getCountry(String code) {
        return countries.getCountryByCodeIgnoreCase(code).orElseThrow(() -> new RuntimeException("Country not supported."));
    }
}
