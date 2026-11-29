package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

/**
 * Wire response for Flutterwave POST /beneficiaries.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record NewCryptoAccountResponseDTO(
        /** Flutterwave returns the string "success", not a boolean. */
        String status,
        String message,
        AccountDetails data
) {
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record AccountDetails(
            @JsonProperty("provider_wallet_id") String providerWalletId,
            @JsonProperty("address") String address,
            String status
    ) {
    }
}
