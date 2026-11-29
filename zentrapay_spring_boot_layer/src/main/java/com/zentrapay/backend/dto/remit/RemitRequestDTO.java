package com.zentrapay.backend.dto.remit;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * POST /api/remittance/send body. First get a quote (POST /api/remittance/quote): the amounts,
 * currencies, destination country, rate and fee all come from it.
 *
 * <p>Three channels:
 * <ul>
 *   <li>USER         - a ZentraPay user abroad ({@code recipientUserId} or {@code recipientPhoneNumber}).</li>
 *   <li>BANK         - a bank account abroad ({@code verificationToken} from /api/payments/verify-account).</li>
 *   <li>MOBILE_MONEY - a mobile money wallet abroad ({@code verificationToken}).</li>
 * </ul>
 */
public record RemitRequestDTO(
        @NotBlank(message = "PIN is required")
        String pin,

        // A new value for every new payment; repeating it returns the first payment instead of paying again
        @NotBlank(message = "Idempotency key missing!")
        @Size(max = 80, message = "Idempotency key is too long")
        String idempotencyKey,

        @NotNull(message = "Please get the exchange rate before sending")
        UUID quoteId,

        @NotBlank(message = "Choose how the recipient is paid")
        String channel,

        UUID recipientUserId,

        @Size(max = 20, message = "The phone number is too long")
        String recipientPhoneNumber,

        // Only used for a mobile money wallet whose network does not share the owner's name
        @Size(max = 120, message = "The recipient name is too long")
        String recipientName,

        String verificationToken,

        @Size(max = 255, message = "The purpose is too long")
        String purpose
) {
}
