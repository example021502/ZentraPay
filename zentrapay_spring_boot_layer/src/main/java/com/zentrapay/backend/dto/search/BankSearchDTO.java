package com.zentrapay.backend.dto.search;

import java.util.UUID;

public record BankSearchDTO(
        UUID bankId,
        String bankName,
        String bankCode,
        String countryCode,
        String type
) {
}