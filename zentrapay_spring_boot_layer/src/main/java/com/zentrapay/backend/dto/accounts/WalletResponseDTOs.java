package com.zentrapay.backend.dto.accounts;

import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.cglib.core.Local;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public class WalletResponseDTOs {

    /// =============================================================
    /// --------------- ALL USER WALLET ACCOUNTS INFORMATION
    /// =============================================================
    public record AllAccountsResponseDTO(
            List<DigitalFiatAccount> fiatAccounts,
            List<CryptoAccount> cryptoAccounts
    ) {
    }

    /// =============================================================
    /// --------------- DIGITAL FIAT ACCOUNT DETAILS
    /// =============================================================
    public record DigitalFiatAccount(
            UUID id,
            String zentag,
            String currencyCode,
            Datatypes.AccountStatus status,
            String phoneNumber,
            String label,
            BigDecimal balance,
            boolean isDefault,
            LocalDateTime createdAt

    ) {
    }

    /// =============================================================
    /// --------------- CRYPTO ACCOUNT DETAILS
    /// =============================================================
    public record CryptoAccount(
            UUID id,
            String currencyCode,
            String networkName,
            String networkCode,
            String address,
            boolean isDefault,
            BigDecimal balance,
            Datatypes.AccountStatus status,
            String label,
            LocalDateTime createdAt
    ) {
    }

    /// =============================================================
    /// --------------- CURRENCY DTO
    /// =============================================================
    public record Currency(
            String code,
            String name
    ) {
    }

    /// =============================================================
    /// --------------- TRANSACTION DTO
    /// =============================================================
    public record Transaction(
            UUID id,
            Datatypes.TransactionDirection direction,
            String internalReference,
            Datatypes.TransactionScope scope,
            String idempotency,
            String amount,
            Datatypes.TransactionStatus status,
            Datatypes.TransactionType type,
            Datatypes.PaymentMethod method,
            Datatypes.Gateway gateway,
            String senderName,
            String receiverName,
            String purpose,
            String failureReason,
            Map<String, Object> metadata,
            LocalDateTime createdAt,
            LocalDateTime updatedAt
    ) {
    }

    /// =============================================================
    /// --------------- TRANSACTION DTO
    /// =============================================================
    public record History(
            List<Transaction> history
    ) {
    }

}
