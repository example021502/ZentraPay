package com.zentrapay.backend.service.AccountsLimit;

import com.zentrapay.backend.entity.AccountsLimitModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.repository.AccountsLimitRepository;
import com.zentrapay.backend.service.common.Money;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;

/**
 * Per-transaction limits by KYC tier. A row in accounts_limits (tier + currency) wins; otherwise the
 * zentrapay.limits.* properties apply. Tier 3 and above has no property limit.
 */
@Service
@RequiredArgsConstructor
public class AccountsLimitServices {

    private final AccountsLimitRepository accountsLimitRepository;

    @Value("${zentrapay.limits.send.tier1}")
    private BigDecimal tier1SendLimit;
    @Value("${zentrapay.limits.send.tier2}")
    private BigDecimal tier2SendLimit;
    @Value("${zentrapay.limits.receive.tier1}")
    private BigDecimal tier1ReceiveLimit;
    @Value("${zentrapay.limits.receive.tier2}")
    private BigDecimal tier2ReceiveLimit;

    public void checkSendLimit(UserModel sender, BigDecimal amount, String currencyCode) {
        short tier = sender.getKycTier();
        BigDecimal limit = override(tier, currencyCode);
        if (limit == null) {
            limit = tier <= 1 ? tier1SendLimit : tier == 2 ? tier2SendLimit : null;
        }
        if (limit != null && amount.compareTo(limit) > 0) {
            throw new IllegalArgumentException("Limit exceeded. You can send up to " + Money.format(currencyCode, limit)
                    + " per transaction at KYC tier " + tier + ". Verify your identity in profile settings to raise it.");
        }
    }

    public void checkReceiveLimit(UserModel receiver, BigDecimal amount, String currencyCode) {
        short tier = receiver.getKycTier();
        BigDecimal limit = tier <= 1 ? tier1ReceiveLimit : tier == 2 ? tier2ReceiveLimit : null;
        if (limit != null && amount.compareTo(limit) > 0) {
            throw new IllegalArgumentException("The recipient cannot receive this amount yet because of their KYC level");
        }
    }

    private BigDecimal override(short tier, String currencyCode) {
        return accountsLimitRepository.findByKycTierAndCurrencyCodeIgnoreCase(tier, currencyCode)
                .map(AccountsLimitModel::getLimit)
                .orElse(null);
    }
}
