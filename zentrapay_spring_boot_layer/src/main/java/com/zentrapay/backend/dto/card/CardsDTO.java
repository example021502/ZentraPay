package com.zentrapay.backend.dto.card;

import com.zentrapay.backend.services.common.Datatypes;

import java.time.LocalDateTime;
import java.util.UUID;

/**
 * A single crypto wallet entry — maps to the frontend {@code CryptoWalletSummary}
 * model. {@code balance} is a decimal {@link String}.
 */
public record CardsDTO(
        UUID cardId,
        String name,
        String brand,
        Datatypes.CardForm cardType,
        String description,
        Boolean active,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
