package com.zentrapay.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Scheduled exchange-rate snapshot (1 unit of {@code base} = {@code rate} units of {@code quote}).
 */
@Entity
@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Table(
        name = "fx_rates",
        indexes = {
                @Index(name = "idx_fx_rates_pair_created", columnList = "base, quote, created_at")
        }
)
public class FxRatesModel {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @Column(name = "base", nullable = false, length = 3, updatable = false)
    private String base;

    @Column(name = "quote", nullable = false, length = 3, updatable = false)
    private String quote;

    // 1 unit of base = rate units of quote
    @Column(name = "rate", nullable = false, precision = 24, scale = 10, updatable = false)
    private BigDecimal rate;

    @Column(name = "source", length = 40, updatable = false)
    private String source = "OPEN EXCHANGE RATES";

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;
}