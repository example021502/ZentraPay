package com.zentrapay.backend.dto.zgrow;

import java.util.UUID;

import com.zentrapay.backend.services.common.Datatypes;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * GET /api/zgrow/rewards item shape.
 */
public record RewardsDTO(
        UUID rewardId,
        Datatypes.RewardType rewardType,
        String title,
        String description,
        BigDecimal worth,
        String currencyCode,
        Boolean isActive,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
