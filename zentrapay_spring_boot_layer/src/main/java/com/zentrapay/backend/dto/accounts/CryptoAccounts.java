package com.zentrapay.backend.dto.accounts;

import com.zentrapay.backend.services.common.Datatypes;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * A single crypto wallet entry — maps to the frontend {@code CryptoWalletSummary}
 * model. {@code balance} is a decimal {@link String}.
 */
public record CryptoAccounts(
        UUID id,
        String label,
        String currencyCode,
        String networkName,
        BigDecimal balance,
        boolean isDefault,
        Datatypes.AccountStatus status,
        LocalDateTime createdAt
) {
}
