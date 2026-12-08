// Wire DTO representing Flutterwave's transfer response payload
package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.zentrapay.backend.services.common.Datatypes;

import java.math.BigDecimal;
import java.util.Locale;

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
    // Resolves ZentraPay's TransactionStatus from the inner transfer status or outer API status
    public Datatypes.TransactionStatus getStatus() {
        String rawState = null;

        // Prefer the inner transfer lifecycle status when available
        if (data != null && data.status() != null && !data.status().isBlank()) {
            rawState = data.status();
        } else if (!"success".equalsIgnoreCase(status) && data == null) {
            return Datatypes.TransactionStatus.FAILED;
        } else if (status != null && !status.isBlank()) {
            rawState = status;
        }

        if (rawState == null || rawState.isBlank()) {
            return Datatypes.TransactionStatus.PENDING;
        }

        // Normalize Flutterwave transfer states into ZentraPay's TransactionStatus enum
        return switch (rawState.trim().toLowerCase(Locale.ROOT)) {
            case "successful", "success", "succeeded", "completed" -> Datatypes.TransactionStatus.SUCCESS;
            case "failed", "failure", "reversed", "cancelled", "canceled", "declined", "error" ->
                    Datatypes.TransactionStatus.FAILED;
            case "new", "pending", "processing", "queued" -> Datatypes.TransactionStatus.PENDING;
            default -> Datatypes.TransactionStatus.PENDING;
        };
    }

    // Returns the gateway-side reference/identifier when present
    public String getGatewayReference() {
        if (data == null) {
            return null;
        }
        if (data.id() != null) {
            return String.valueOf(data.id());
        }
        return data.reference();
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record TransferData(
            // Provider-assigned transfer identifier (Object in DTO in case v4 returns string IDs)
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