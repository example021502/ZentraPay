package com.zentrapay.backend.dto.converter;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Map;
import java.util.UUID;

/**
 * Request / response shapes of the converter endpoints (/api/converter/*).
 */
public final class ConverterDTOs {

    private ConverterDTOs() {
    }

    /**
     * GET /rates - maps each currency code to the rate from {@code base}.
     */
    public record RatesDTO(String base, Map<String, Object> rates) {
    }

    /**
     * GET /quote - what a conversion would give right now. Nothing moves.
     */
    public record ConversionQuoteDTO(String from, String to, BigDecimal amount, BigDecimal rate,
                                     BigDecimal convertedAmount, UUID rateId, LocalDateTime rateEffectiveAt) {
    }

    /**
     * POST /convert body.
     */
    public record ConvertRequestDTO(
            @NotBlank(message = "From currency is required") String from,
            @NotBlank(message = "To currency is required") String to,
            @NotNull(message = "Amount is required")
            @DecimalMin(value = "0.01", message = "Amount must be greater than zero") BigDecimal amount,
            // Optional: the rate shown to the user. The conversion is refused if it has changed since
            BigDecimal expectedRate,
            UUID rateId,
            String purpose,
            // Optional but recommended: a new value per conversion, so a repeated request converts once
            @Size(max = 80, message = "Idempotency key is too long") String idempotencyKey
    ) {
    }

    /**
     * POST /convert response.
     */
    public record ConvertResponseDTO(BigDecimal convertedAmount, BigDecimal rate, String from, String to,
                                     BigDecimal amount, UUID transactionId, String internalReference) {
    }

    /**
     * One row of GET /history.
     */
    public record ConversionHistoryDTO(String fromCurrency, String toCurrency, BigDecimal amount,
                                       BigDecimal convertedAmount, LocalDateTime createdAt) {
    }
}
