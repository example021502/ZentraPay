package com.zentrapay.backend.dto.transaction.requests;

import com.zentrapay.backend.services.common.Datatypes;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * A NATIONAL payment: sender and recipient are in the same country and exactly one currency is involved.
 * It is both the currency debited and the currency received. To pay in another currency, convert first
 * (/api/converter). Payments to another country go through /api/remittance.
 * The server chooses the gateway (Paystack, with Flutterwave as the failover).
 */
public record RemittanceRequest(
        @NotBlank(message = "PIN missing!")
        String pin,

        // A new value for every new payment; repeating it returns the first payment instead of paying again
        @NotBlank(message = "Idempotency key missing!")
        @Size(max = 80, message = "Idempotency key is too long")
        String idempotencyKey,

        @NotNull(message = "Receiver name missing!")
        String receiverName,
        @NotNull(message = "Receiver phone number missing!")
        String receiverPhoneNumber,
        @NotNull(message = "Receiver account identifier missing!")
        String receiverAccountIdentifier

) {

    public record AppUserDetails(
            @NotNull(message = "Recipient missing!")
            UUID userId,
            // Optional: the recipient account that was picked. It must hold the payment currency
            String zentag
    ) {
    }

    public record BankDetails(
            @NotBlank(message = "Please verify the account before sending")
            String verificationToken
    ) {
    }

    public record MobileMoneyDetails(
            @NotBlank(message = "Please verify the wallet before sending")
            String verificationToken
    ) {
    }

    public record TransferDetails(
            @NotNull(message = "Amount is required")
            @DecimalMin(value = "0.50", message = "Amount must be at least 0.50")
            BigDecimal amount,

            @NotBlank(message = "Currency code is required")
            String currencyCode,

            @Size(max = 255, message = "The purpose is too long")
            String purpose
    ) {
    }


}
