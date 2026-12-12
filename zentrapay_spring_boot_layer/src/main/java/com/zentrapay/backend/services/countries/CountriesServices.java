package com.zentrapay.backend.services.countries;

import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.CountriesRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class CountriesServices {

    private final CountriesRepository countries;

    @Transactional(readOnly = true)
    public CountriesModel countryFor(String countryCode) {
        return countries.getCountryByCodeIgnoreCase(countryCode)
                .orElseThrow(() -> new ResourceNotFoundException("Country not supported."));
    }
}
