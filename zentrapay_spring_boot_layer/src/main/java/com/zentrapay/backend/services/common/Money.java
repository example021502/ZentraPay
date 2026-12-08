package com.zentrapay.backend.services.common;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Locale;

// Shared rules for amounts and currency codes
public final class Money {

    private Money() {
    }

    public static BigDecimal scale(BigDecimal amount) {
        return amount.setScale(2, RoundingMode.HALF_UP);
    }

    // A payable amount: present and greater than zero after rounding to two decimals
    public static BigDecimal requirePositive(BigDecimal amount) {
        if (amount == null || scale(amount).signum() <= 0) {
            throw new IllegalArgumentException("Amount must be greater than zero");
        }
        return scale(amount);
    }

    public static String code(String currencyCode) {
        if (currencyCode == null || currencyCode.isBlank()) {
            throw new IllegalArgumentException("Currency code is required");
        }
        return currencyCode.trim().toUpperCase(Locale.ROOT);
    }

    // "GHS 10.00"
    public static String format(String currencyCode, BigDecimal amount) {
        return currencyCode + " " + scale(amount).toPlainString();
    }
}
