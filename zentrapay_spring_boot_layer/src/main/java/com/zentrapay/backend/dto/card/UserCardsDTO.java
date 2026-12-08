package com.zentrapay.backend.dto.card;

import com.zentrapay.backend.services.common.Datatypes;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * A single crypto wallet entry — maps to the frontend {@code CryptoWalletSummary}
 * model. {@code balance} is a decimal {@link String}.
 */
public record UserCardsDTO(
        UUID id,
        UUID userId,
        UUID accountId,
        UUID cardId,
        BigDecimal balance,
        String name,
        String currencyCode,
        String provider,
        String last4,
        String brand,
        Datatypes.CardType type,
        Integer expiryMonth,
        Integer expiryYear,
        String billingCountry,
        Boolean isDefault,
        Boolean nfcEnabled,
        Boolean qrEnabled,
        Datatypes.CardStatus status,
        LocalDateTime issuedAt,
        LocalDateTime updatedAt,
        LocalDateTime lastUsedAt
) {
}
