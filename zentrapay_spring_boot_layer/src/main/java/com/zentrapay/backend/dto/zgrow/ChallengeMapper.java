package com.zentrapay.backend.dto.zgrow;

import com.zentrapay.backend.entity.ChallengesModel;
import com.zentrapay.backend.entity.UserChallengesModel;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

public class ChallengeMapper {

    private ChallengeMapper() {
    }

    public static ChallengesResponseDTO toChallengeResponseDTO(ChallengesModel model) {
        if (model == null) return null;
        // A challenge carries one reward; the app reads it from the first "target" entry
        List<ChallengesTargetResponseDTO> targets = model.getReward() == null
                ? List.of()
                : List.of(new ChallengesTargetResponseDTO(model.getId(), null, model.getReward(), null, 1));
        return new ChallengesResponseDTO(
                model.getId(),
                model.getTitle(),
                model.getDescription(),
                model.getCategory(),
                model.getChallengeType(),
                model.getDurationDays(),
                model.getActive(),
                model.getStartDate(),
                model.getEndDate(),
                targets
        );
    }

    public static UserChallengesResponseDTO toUserChallengeResponseDTO(UserChallengesModel model) {
        if (model == null) return null;
        // Progress percentage for the app's progress bar (0 to 100); 0 when no target was set
        double progress = 0.0;
        BigDecimal current = model.getCurrentAmount() == null ? BigDecimal.ZERO : model.getCurrentAmount();
        if (model.getTargetAmount() != null && model.getTargetAmount().signum() > 0) {
            progress = current.multiply(BigDecimal.valueOf(100))
                    .divide(model.getTargetAmount(), 2, RoundingMode.HALF_UP)
                    .doubleValue();
            progress = Math.max(0.0, Math.min(100.0, progress));
        }
        return new UserChallengesResponseDTO(
                model.getId(),
                model.getUserId(),
                toChallengeResponseDTO(model.getChallenge()),
                model.getStatus(),
                current,
                model.getTargetAmount(),
                progress,
                model.getStartedAt(),
                model.getEndsAt(),
                model.getCompletedAt(),
                List.of()
        );
    }
}
