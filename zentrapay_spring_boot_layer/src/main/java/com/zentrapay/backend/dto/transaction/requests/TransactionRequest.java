package com.zentrapay.backend.dto.transaction.requests;

import com.zentrapay.backend.services.common.Datatypes;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Request DTO for national single-currency payments (same country, single currency).
 * Cross-currency conversions use /api/converter and cross-border transfers use /api/remittance.
 */
public record TransactionRequest(
        @NotBlank(message = "Idempotency key is required.")
        @Size(max = 80, message = "Invalid idempotency key.")
        String idempotencyKey,

        @NotNull(message = "Transaction type is required.")
        Datatypes.TransactionType transactionType,

        @NotNull(message = "Receiver type is required.")
        Datatypes.ReceiverType receiverType,

        @NotNull(message = "Transfer details are required.")
        @Valid
        TransferDetails transfer,

        @Valid
        WalletReceiver wallet,

        @Valid
        BankReceiver bank,

        @Valid
        MobileMoneyReceiver mobileMoney,

        @Size(max = 255, message = "Purpose must be at most 255 characters")
        String purpose,

        @NotBlank(message = "PIN is required")
        @Size(min = 4, max = 6, message = "PIN must be between 4 and 6 characters")
        String pin
) {

    public record TransferDetails(
            @NotNull(message = "Amount is required")
            @DecimalMin(value = "0.50", message = "Amount must be at least 0.50")
            BigDecimal amount,
            @NotBlank(message = "Currency code is required")
            @Pattern(regexp = "^[A-Za-z]{3}$", message = "Currency code must be a valid 3-letter ISO code")
            String currencyCode
    ) {
    }

    public record WalletReceiver(
            @NotNull(message = "Recipient user ID is required")
            UUID userId,

            // Optional target wallet tag; when provided, must match the transfer currency
            @Size(max = 64, message = "Zentag must be at most 64 characters")
            String zentag
    ) {
    }

    public record BankReceiver(
            @NotBlank(message = "Provider name verification token is required")
            String bankName,
            @NotBlank(message = "Provider code is required")
            String bankCode,
            @NotBlank(message = "Receiver identifier is required")
            String receiverIdentifier,
            @NotBlank(message = "Account name is required")
            String accountName

    ) {
    }

    public record MobileMoneyReceiver(
            @NotBlank(message = "Provider name verification token is required")
            String providerName,
            @NotBlank(message = "Provider code is required")
            String providerCode,
            @NotBlank(message = "Receiver account name is required")
            String accountName,
            @NotBlank(message = "Receiver phone number is required")
            String receiverIdentifier
    ) {
    }

    @AssertTrue(message = "Receiver details must match receiverType and omit other receiver blocks")
    public boolean isReceiverDetailsValid() {
        if (receiverType == null) {
            return false;
        }
        return switch (receiverType) {
            case WALLET -> wallet != null && bank == null && mobileMoney == null;
            case BANK -> bank != null && wallet == null && mobileMoney == null;
            case MOBILE_MONEY -> mobileMoney != null && wallet == null && bank == null;
        };
    }
}