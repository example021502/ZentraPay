package com.zentrapay.backend.dto.remit;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * What the recipient gets and what it costs, shown before any money moves.
 * {@code quoteId} is sent back with the payment, which then uses exactly these figures until
 * {@code expiresAt}. GET /rates returns an indicative preview without a quoteId.
 */
public record RemitQuoteResponseDTO(
        UUID quoteId,
        String sourceCurrencyCode,
        String destinationCurrencyCode,
        String destinationCountryCode,
        BigDecimal exchangeRate,
        BigDecimal sourceAmount,
        BigDecimal destinationAmount,
        BigDecimal fee,
        BigDecimal totalDebit,
        LocalDateTime rateEffectiveAt,
        LocalDateTime expiresAt
) {
}
