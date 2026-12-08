package com.zentrapay.backend.entity;

import com.zentrapay.backend.services.common.Datatypes;
import jakarta.persistence.*;
import lombok.Data;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

// Stores bank and mobile-money channel metadata synced from payment gateways per currency/corridor.
@Entity
@Data
@Table(name = "accounts_limits", uniqueConstraints = @UniqueConstraint(
        name = "uk_accounts_limits_tier_currency", columnNames = {"kyc_tier", "currency_code"}))

public class AccountsLimitModel {
    // Primary identifier for the synced bank/channel record.
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    // Gateway-specific bank or channel code (matches GatewayRecipientsModel.channelCode).
    @Column(name = "limit_amount", nullable = false, precision = 19, scale = 4)
    private BigDecimal limit;

    // ISO currency code such as KES, NGN, or GHS.
    @Column(name = "currency_code", nullable = false, length = 3)
    private String currencyCode;

    // Display name of the bank or mobile-money institution.
    @Column(name = "kyc_tier", nullable = false)
    private short kycTier;

    // Transaction direction
    @Column(name = "direction", nullable = false, length = 3)
    private Datatypes.TransactionDirection direction;

    // Date created
    @CreationTimestamp
    @Column(name = "created_at", updatable = false, nullable = false)
    private LocalDateTime createdAt;

    // Date updated
    @org.hibernate.annotations.UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;
}
