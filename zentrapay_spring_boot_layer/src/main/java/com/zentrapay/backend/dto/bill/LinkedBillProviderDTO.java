package com.zentrapay.backend.dto.bill;

import java.time.LocalDateTime;
import java.util.UUID;

// A biller account the user has paid before
public record LinkedBillProviderDTO(
        UUID id,
        UUID providerId,
        String providerName,
        String customerReference,
        String currencyCode,
        String label,
        String customerName,
        boolean active,
        LocalDateTime linkedAt
) {
}
