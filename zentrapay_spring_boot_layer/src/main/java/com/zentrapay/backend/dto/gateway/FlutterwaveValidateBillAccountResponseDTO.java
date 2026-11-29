package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.math.BigDecimal;

// Flutterwave's reply to a bill customer check
@JsonIgnoreProperties(ignoreUnknown = true)
public record FlutterwaveValidateBillAccountResponseDTO(
        // Flutterwave's v3 replies carry a "status" string ("success" / "error")
        String status,
        Boolean success,
        String message,
        CustomerData data
) {
    public boolean accepted() {
        return data != null && ("success".equalsIgnoreCase(status) || Boolean.TRUE.equals(success));
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record CustomerData(
            String name,
            String billerCode,
            String customer,
            String productCode,
            String email,
            BigDecimal fee,
            Long max,
            Long min
    ) {
    }
}
