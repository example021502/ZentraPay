package com.zentrapay.backend.service.common;

import java.util.UUID;

// Client idempotency keys are stored per user, so two users can never collide on (or probe) each other's keys
public final class IdempotencyKeys {

    public static final int MAX_CLIENT_KEY_LENGTH = 80;

    private IdempotencyKeys() {
    }

    public static String scoped(UUID userId, String clientKey) {
        if (clientKey == null || clientKey.isBlank()) {
            throw new IllegalArgumentException("Idempotency key missing!");
        }
        String key = clientKey.trim();
        if (key.length() > MAX_CLIENT_KEY_LENGTH) {
            throw new IllegalArgumentException("The idempotency key is too long");
        }
        return userId + ":" + key;
    }
}
