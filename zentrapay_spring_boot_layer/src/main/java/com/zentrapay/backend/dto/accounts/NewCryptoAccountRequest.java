package com.zentrapay.backend.dto.accounts;

import jakarta.validation.constraints.NotBlank;

/**
 * Request body for {@code POST /api/wallets/fiat} — matches the frontend
 * {@code createFiatWallet(...)} payload {@code {walletName,currencyCode,countryCode?}}.
 */
public record NewCryptoAccountRequest(
        @NotBlank(message = "Account name is required") String accountName,
        @NotBlank(message = "Currency code is required") String currencyCode,
        @NotBlank(message = "Provider is required") String provider,
        @NotBlank(message = "Network name is required") String networkName,
        @NotBlank(message = "Network code is required") String networkCode,
        @NotBlank(message = "Chain id is required") String chainId,
        Boolean isDefault,
        String countryCode
) {
}
