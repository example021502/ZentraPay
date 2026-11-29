package com.zentrapay.backend.dto.gateway;

import java.util.UUID;

// The user's customer record on a payment gateway
public record GatewayCustomerDTO(
        UUID id,
        String code,
        String email,
        String firstName,
        String lastName,
        String phone
) {
}
