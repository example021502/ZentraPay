package com.zentrapay.backend.entity;

import jakarta.persistence.*;
import lombok.Data;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

// A cross-border rate offer shown to the sender before they send. The payment uses exactly these figures.
@Entity
@Data
@Table(name = "fx_quotes", indexes = @Index(name = "idx_fx_quotes_user", columnList = "user_id, created_at"))
public class FxQuoteModel {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    @Column(name = "source_currency_code", nullable = false, length = 3, updatable = false)
    private String sourceCurrencyCode;

    @Column(name = "destination_currency_code", nullable = false, length = 3, updatable = false)
    private String destinationCurrencyCode;

    @Column(name = "destination_country_code", nullable = false, length = 3, updatable = false)
    private String destinationCountryCode;

    // 1 unit of the source currency = rate units of the destination currency
    @Column(name = "rate", nullable = false, precision = 24, scale = 10, updatable = false)
    private BigDecimal rate;

    // The stored exchange_rates row used; empty for a same-currency, inverse or via-USD rate
    @Column(name = "rate_id", updatable = false)
    private UUID rateId;

    @Column(name = "rate_effective_at", updatable = false)
    private LocalDateTime rateEffectiveAt;

    @Column(name = "source_amount", nullable = false, precision = 19, scale = 4, updatable = false)
    private BigDecimal sourceAmount;

    @Column(name = "destination_amount", nullable = false, precision = 19, scale = 4, updatable = false)
    private BigDecimal destinationAmount;

    @Column(name = "fee", nullable = false, precision = 19, scale = 4, updatable = false)
    private BigDecimal fee;

    @Column(name = "total_debit", nullable = false, precision = 19, scale = 4, updatable = false)
    private BigDecimal totalDebit;

    @Column(name = "expires_at", nullable = false, updatable = false)
    private LocalDateTime expiresAt;

    @Column(name = "used_at")
    private LocalDateTime usedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;
}
