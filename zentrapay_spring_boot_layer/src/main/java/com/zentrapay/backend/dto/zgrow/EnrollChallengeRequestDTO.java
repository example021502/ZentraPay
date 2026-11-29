package com.zentrapay.backend.dto.zgrow;

import jakarta.validation.constraints.DecimalMin;
import java.math.BigDecimal;
import jakarta.validation.constraints.NotNull;

import java.util.UUID;

// Payload sent by frontend when accepting a challenge
public record EnrollChallengeRequestDTO(
        @NotNull(message = "Challenge ID is required")
        UUID challengeId,
        // The user's own savings target for this challenge; optional
        @DecimalMin(value = "0.01", message = "The target must be greater than zero")
        BigDecimal targetAmount
) {}