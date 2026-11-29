package com.zentrapay.backend.dto.accounts;

import jakarta.validation.constraints.NotBlank;

/**
 * Request body for {@code POST /api/wallets/fiat} — matches the frontend
 * {@code createFiatWallet(...)} payload {@code {walletName,currencyCode,countryCode?}}.
 */
public record NewFiatAccountRequest(
        @NotBlank(message = "Account name is required") String accountName,
        @NotBlank(message = "Currency code is required") String currencyCode,
        String countryCode
) {
}
