package com.zentrapay.backend.dto.providers;


import jakarta.validation.constraints.NotBlank;

public class ProvidersRequestDTOs {
    /// =============================================================
    /// --------------- PROVIDER VERIFY ACCOUNT REQUEST
    /// =============================================================
    public record VerifyAccountRequest(
            @NotBlank(message = "Institution Name missing")
            String institutionName,
            @NotBlank(message = "Institution Code missing")
            String institutionCode,
            @NotBlank(message = "Institution type missing")
            String type,
            @NotBlank(message = "Account identifier missing")
            String accountNumber,
            @NotBlank(message = "Country code missing")
            String countryCode
    ) {
    }

}
