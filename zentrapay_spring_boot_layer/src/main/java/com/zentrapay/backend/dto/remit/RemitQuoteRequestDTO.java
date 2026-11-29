package com.zentrapay.backend.dto.remit;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

/**
 * POST /api/remittance/quote body: asks for the rate, fee and amounts before sending.
 * The destination currency defaults to the destination country's own currency.
 */
public record RemitQuoteRequestDTO(
        @NotNull(message = "Amount is required")
        @DecimalMin(value = "0.50", message = "Amount must be at least 0.50")
        BigDecimal amount,

        @NotBlank(message = "Source currency code is required")
        String sourceCurrencyCode,

        @NotBlank(message = "Destination country is required")
        String destinationCountryCode,

        String destinationCurrencyCode
) {
}
