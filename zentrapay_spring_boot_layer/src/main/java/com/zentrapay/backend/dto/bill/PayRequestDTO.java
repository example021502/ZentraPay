package com.zentrapay.backend.dto.bill;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.UUID;

// A bill is a national payment: one currency, the one of the biller's country
public record PayRequestDTO(
        @NotBlank(message = "pin is required")
        String pin,

        // A new value for every new payment; repeating it returns the first payment instead of paying again
        @NotBlank(message = "Idempotency key is required")
        @Size(max = 80, message = "Idempotency key is too long")
        String idempotencyKey,

        @NotNull(message = "providerId is required")
        UUID providerId,

        @NotBlank(message = "customer Reference is required")
        @Size(max = 60, message = "The customer reference is too long")
        String customerReference,

        // The name returned by /validate, kept with the saved biller account
        @Size(max = 150, message = "The account name is too long")
        String accountName,

        @NotNull(message = "amount is required")
        @DecimalMin(value = "0.50", message = "amount must be at least 0.50")
        BigDecimal amount,

        @NotBlank(message = "currencyCode is required")
        String currencyCode
) {
}
