package com.zentrapay.backend.dto.transaction;

/**
 * GET /api/payment-channels — one selectable bank/mobile-money destination.
 */
public record PaymentChannelDTO(
        String channelCode,
        String channelName,
        String channelType,
        String countryCode,
        String gateway
) {
}
