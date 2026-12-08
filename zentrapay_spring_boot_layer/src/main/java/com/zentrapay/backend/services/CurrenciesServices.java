package com.zentrapay.backend.services;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class CurrenciesServices {

    // Check if a currency is supported
    public boolean sameCurrency(String currencyCode1, String currencyCode2) {
        return currencyCode1.equalsIgnoreCase(currencyCode2);
    }
}