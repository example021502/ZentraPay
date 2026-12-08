package com.zentrapay.backend.services.common;

import java.util.Currency;
import java.util.Locale;

public class CurrencyUtil {

    // The ISO currency of a two-letter country code, from the Java runtime's own tables
    public static String getCurrencyCode(String countryCode) {
        try {
            Locale locale = Locale.of("", countryCode.trim().toUpperCase(Locale.ROOT));
            Currency currency = Currency.getInstance(locale);
            if (currency != null) {
                return currency.getCurrencyCode();
            }
        } catch (IllegalArgumentException unknownCountry) {
            // handled below
        }
        throw new IllegalArgumentException("No currency is known for the country " + countryCode);
    }
}
