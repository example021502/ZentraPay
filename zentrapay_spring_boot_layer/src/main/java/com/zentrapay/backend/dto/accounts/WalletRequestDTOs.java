package com.zentrapay.backend.dto.accounts;

import com.zentrapay.backend.services.common.Datatypes;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;

import java.math.BigDecimal;
import java.util.UUID;

public class WalletRequestDTOs {

    /// =============================================================
    /// --------------- NEW WALLET CREATION REQUEST
    /// =============================================================
    public record NewDigitalFiatAccountRequest(
            @NotBlank(message = "Account label missing")
            String label,
            @NotBlank(message = "Currency code missing")
            String currencyCode
    ) {
    }

    /// =============================================================
    /// --------------- NEW CRYPTO WALLET CREATION REQUEST
    /// =============================================================
    public record NewCryptoAccountRequest(
            @NotBlank(message = "Account label missing")
            String label,
            @NotBlank(message = "Network name missing")
            String networkName,
            @NotBlank(message = "Network code missing")
            String networkCode,
            @NotBlank(message = "Currency code missing")
            String currencyCode
    ) {
    }

    /// =============================================================
    /// --------------- TRANSFER REQUEST
    /// =============================================================
    public record TransferRequest(
            @NotBlank(message = "Transaction PIN missing")
            String pin,

            @NotBlank(message = "Idempotency key missing")
            @Size(max = 128, message = "Idempotency key must be 128 characters or fewer")
            String idempotencyKey,

            @NotNull(message = "Transaction type missing")
            Datatypes.TransactionType transactionType,

            @NotNull(message = "Transfer details missing")
            @Valid
            Transfer transfer,

            String purpose,

            @Valid
            AppUser user,

            @Valid
            ExternalRecipient externalRecipient
    ) {


        public record AppUser(
                UUID userId,
                String zentag
        ) {
        }

        public record ExternalRecipient(
                String accountIdentifier,
                String accountName,
                String institutionName,
                String institutionCode,
                String countryCode,
                String type
        ) {
        }

        public record Transfer(
                @NotBlank(message = "Source currency code missing")
                String sourceCurrencyCode,
                @NotBlank(message = "Destination currency code missing")
                String destinationCurrencyCode,
                @NotNull(message = "Amount missing")
                BigDecimal sourceAmount,
                BigDecimal destinationAmount
        ) {
        }

        // Comment: Compact constructor validating required transfer payload and recipient presence by transaction type
        public TransferRequest {
            if (transfer == null) {
                throw new IllegalArgumentException("Transfer details are required.");
            }
            if (user == null && externalRecipient == null) {
                throw new IllegalArgumentException("Recipient details are missing.");
            }
            if (Datatypes.TransactionType.P2P_TRANSFER.equals(transactionType) && user == null) {
                throw new IllegalArgumentException("User details are missing.");
            }
            if (Datatypes.TransactionType.WITHDRAWAL.equals(transactionType) && externalRecipient == null) {
                throw new IllegalArgumentException("External recipient details are missing.");
            }
        }
    }

}
