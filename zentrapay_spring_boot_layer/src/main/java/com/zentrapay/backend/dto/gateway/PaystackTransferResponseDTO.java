// Wire DTO representing Paystack's POST /transfer response payload
package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

/**
 * Wire response for Paystack POST /transfer.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record PaystackTransferResponseDTO(
        // Top-level API status flag (true on accepted request, false on error)
        Boolean status,
        String message,
        TransferData data
) {
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record TransferData(
            // Numeric internal Paystack transfer ID
            Long id,
            // Provider transfer code (e.g., TRF_1ptvuv321ahaa7q)
            @JsonProperty("transfer_code") String transferCode,
            // ZentraPay's unique idempotency reference passed in the request
            String reference,
            // Transfer amount in minor currency units (kobo, pesewas, cents)
            Long amount,
            // ISO currency code (e.g., NGN, GHS, KES, ZAR)
            String currency,
            // Funding source (always "balance")
            String source,
            // Transfer narration/reason
            String reason,
            // Numeric internal Paystack recipient ID
            Long recipient,
            // Transfer lifecycle status: pending | otp | success | failed | reversed
            String status
    ) {
    }
}