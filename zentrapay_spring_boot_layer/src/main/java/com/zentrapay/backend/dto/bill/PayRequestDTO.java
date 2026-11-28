package com.zentrapay.backend.dto.bill;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;
import java.util.UUID;

public record PayRequestDTO(
        @NotBlank(message = "pin is required")
        String pin,

        @NotNull(message = "Idempotency key is required")
        String idempotencyKey,

        @NotNull(message = "providerId is required")
        UUID providerId,

        @NotBlank(message = "customer Reference is required")
        String customerReference,

        @NotBlank(message = "Account name is required")
        String accountName,

        @NotNull(message = "amount is required")
        @DecimalMin(value = "0.01", message = "amount must be positive")
        BigDecimal amount,

        @NotBlank(message = "currencyCode is required")
        String currencyCode
) {
}
