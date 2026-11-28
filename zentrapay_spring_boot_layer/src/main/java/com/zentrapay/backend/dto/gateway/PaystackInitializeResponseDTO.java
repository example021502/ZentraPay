package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

/**
 * Wire response for Paystack POST /transaction/initialize.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record PaystackInitializeResponseDTO(
        Boolean status,
        String message,
        InitData data
) {
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record InitData(
            @JsonProperty("authorization_url") String authorizationUrl,
            @JsonProperty("access_code") String accessCode,
            String reference
    ) {
    }
}