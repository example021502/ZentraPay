package com.zentrapay.backend.services;

import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class KycServices {
    @Value("${TIER_2_LIMIT:50.00}")
    BigDecimal tier2Limit;

    public void verifyUserKycLevel(short level, BigDecimal amount) {
        switch (level) {
            case 1 -> throw new RuntimeException("Please finish your kyc verification first.");
            case 2 -> {
                if (tier2Limit.subtract(amount).compareTo(BigDecimal.ZERO) < 0) {
                    throw new RuntimeException("limit exceeded. Your tier level limit is '" + tier2Limit + "'. Finish your kyc verification and access the maximum limit possible.");
                }
            }
            default -> throw new IllegalArgumentException("Invalid kyc level (" + level + ")");
        }
    }

}
