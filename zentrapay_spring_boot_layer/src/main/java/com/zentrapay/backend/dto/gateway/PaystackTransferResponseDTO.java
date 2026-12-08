// Wire DTO representing Paystack's POST /transfer response payload
package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.zentrapay.backend.services.common.Datatypes;

import java.time.OffsetDateTime;
import java.util.Locale;

/**
 * Wire response for Paystack POST /transfer (identical for bank and mobile_money recipients).
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record PaystackTransferResponseDTO(
        // Top-level API status flag (true on accepted request, false on error)
        Boolean status,
        String message,
        TransferData data
) {
    public boolean isAccepted() {
        return Boolean.TRUE.equals(status) && data != null && data.transferCode() != null;
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record TransferData(
            @JsonProperty("transfer_code") String transferCode,
            // ZentraPay's unique idempotency reference passed in the request
            String reference,
            // Transfer amount in minor currency units (kobo, pesewas, cents)
            Long amount,
            // ISO currency code (e.g., NGN, GHS, KES, ZAR)
            String currency,
            // Transfer narration/reason
            String reason,
            // Numeric internal Paystack recipient ID
            Long recipient,
            // Transfer lifecycle status: pending | otp | received | success | failed | reversed | blocked | abandoned
            String status,
            // Optional processor failure details when status is failed/reversed
            Object failures,
            @JsonProperty("createdAt") OffsetDateTime createdAt,
            @JsonProperty("updatedAt") OffsetDateTime updatedAt
    ) {
        public boolean isFinalSuccess() {
            return "success".equalsIgnoreCase(status);
        }

        public boolean isFinalFailure() {
            return status != null && switch (status.toLowerCase()) {
                case "failed", "reversed", "blocked", "abandoned" -> true;
                default -> false;
            };
        }

        // Comment: Resolves a raw Paystack or Flutterwave status string into ZentraPay's TransactionStatus enum
        public Datatypes.TransactionStatus resolveGatewayStatus(String gatewayStatus) {
            if (gatewayStatus == null || gatewayStatus.isBlank()) {
                return Datatypes.TransactionStatus.PENDING;
            }

            // Comment: Normalize gateway status strings across Paystack and Flutterwave transfer/charge states
            return switch (gatewayStatus.trim().toLowerCase(Locale.ROOT)) {
                case "success", "successful", "succeeded", "completed" -> Datatypes.TransactionStatus.SUCCESS;
                case "failed", "failure", "reversed", "cancelled", "canceled", "declined", "blocked", "abandoned" ->
                        Datatypes.TransactionStatus.FAILED;
                case "pending", "processing", "otp", "received", "queued", "new" -> Datatypes.TransactionStatus.PENDING;
                default -> Datatypes.TransactionStatus.PENDING;
            };
        }
    }
}