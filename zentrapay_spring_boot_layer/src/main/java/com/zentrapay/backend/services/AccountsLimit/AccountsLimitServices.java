package com.zentrapay.backend.services.AccountsLimit;

import com.zentrapay.backend.entity.AccountsLimitModel;
import com.zentrapay.backend.entity.FxRatesModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.AccountsLimitRepository;
import com.zentrapay.backend.services.FxRateServices;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;

/**
 * Per-transaction limits by KYC tier. A row in accounts_limits (tier + currency) wins; otherwise the
 * zentrapay.limits.* properties apply. Tier 3 and above has no property limit.
 */
@Service
@RequiredArgsConstructor
public class AccountsLimitServices {

    private final AccountsLimitRepository limits;
    private final FxRateServices fxRates;

    public void checkLimit(short level, Datatypes.TransactionDirection direction, BigDecimal amount, String currencyCode) throws IllegalAccessException {
        if (level != 1 && level != 2 && level != 3) {
            throw new IllegalAccessException("Invalid tier level.");
        }
        AccountsLimitModel a = limits.getAccountLimitByTierLevelAndDirection(level, direction).orElseThrow(() -> new ResourceNotFoundException("Limit details not found."));
        if (currencyCode.equalsIgnoreCase(a.getCurrencyCode())) {
            if (amount.compareTo(a.getLimit()) > 0) {
                throw new RuntimeException("Limit exceeded. Your kyc level is : " + level + ". Please update your kyc level for higher limits.");
            }
            return;
        }
        FxRatesModel rate = fxRates.latestRateFor(a.getCurrencyCode(), currencyCode);
        BigDecimal convertedQuote = amount.multiply(rate.getRate());
        if (convertedQuote.compareTo(a.getLimit()) > 0) {
            throw new RuntimeException("Limit exceeded. Your kyc level is : " + level + ". Please update your kyc level for higher limits.");
        }
    }

}
