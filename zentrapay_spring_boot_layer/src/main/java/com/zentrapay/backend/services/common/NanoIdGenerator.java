package com.zentrapay.backend.services.common;

import java.security.SecureRandom;

public class NanoIdGenerator {

    private static final String DEFAULT_ALPHABET = "_-0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ";
    private static final SecureRandom RANDOM = new SecureRandom();

    public static String generate(String prefix, int size) {
        return prefix + randomNanoId(DEFAULT_ALPHABET, size);
    }

    // Comment: Custom alphabet and length generator
    public static String randomNanoId(String alphabet, int size) {
        StringBuilder builder = new StringBuilder(size);
        for (int i = 0; i < size; i++) {
            int randomIndex = RANDOM.nextInt(alphabet.length());
            builder.append(alphabet.charAt(randomIndex));
        }
        return builder.toString();
    }
}