// Wire DTO representing Flutterwave's transfer response payload
package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

import java.math.BigDecimal;

/**
 * Wire response for Flutterwave transfer execution.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record FlutterwaveTransferResponseDTO(
        // Flutterwave returns "success" or "error" as a string, not a boolean
        String status,
        String message,
        TransferData data
) {
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record TransferData(
            // Provider-assigned transfer identifier
            Long id,
            // Destination account number when returned in snake_case
            @JsonProperty("account_number") String accountNumber,
            // Destination bank or mobile money operator code
            @JsonProperty("bank_code") String bankCode,
            // Recipient full name when returned by the endpoint
            @JsonProperty("full_name") String fullName,
            // Transfer amount in major currency units
            BigDecimal amount,
            // Transfer fee charged by Flutterwave when returned
            BigDecimal fee,
            // Currency code (e.g., NGN, GHS, KES)
            String currency,
            // Lifecycle status: NEW, PROCESSING, PENDING, SUCCESSFUL, FAILED, REVERSED
            String status,
            // ZentraPay's unique transfer reference
            String reference,
            // Transfer description/narration
            String narration,
            // Optional provider metadata payload
            Object meta
    ) {
    }
}