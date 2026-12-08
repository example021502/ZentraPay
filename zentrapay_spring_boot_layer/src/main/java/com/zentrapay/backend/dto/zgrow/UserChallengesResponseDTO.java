package com.zentrapay.backend.dto.zgrow;

import com.zentrapay.backend.services.common.Datatypes;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

/**
 * A user's enrollment in a challenge, with their progress and ledger.
 */
public record UserChallengesResponseDTO(
        UUID id,
        UUID userId,
        ChallengesResponseDTO challenge,
        Datatypes.ChallengeStatus status,
        BigDecimal currentAmount,
        BigDecimal targetAmount,
        Double progressPercentage, // Pre-calculated for Flutter progress bar UI
        LocalDateTime startedAt,
        LocalDateTime endsAt,
        LocalDateTime completedAt,
        List<ChallengesProgressResponseDTO> progressLogs
) {
}
