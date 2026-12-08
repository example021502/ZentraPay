package com.zentrapay.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

// Comment: JPA entity mapped to fee_rules for corridor, channel, and transaction-type fee configuration
@Entity
@Table(
        name = "fee_rules",
        indexes = {
                @Index(
                        name = "idx_fee_rules_lookup",
                        columnList = "transaction_type, channel, source_currency, target_currency, is_active"
                )
        }
)
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class FeeRuleModel {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    // Comment: e.g., P2P_INTERNAL, DEPOSIT, WITHDRAWAL, FX_SWAP, CROSS_BORDER
    @Column(name = "transaction_type", length = 40, nullable = false)
    private String transactionType;

    // Comment: e.g., WALLET, PAYSTACK, FLUTTERWAVE, ONAFRIQ, AFRILINK
    @Column(name = "channel", length = 40, nullable = false)
    private Channel channel;

    @Column(name = "source_currency", length = 3, nullable = false)
    private String sourceCurrency;

    @Column(name = "target_currency", length = 3, nullable = false)
    private String targetCurrency;

    @Builder.Default
    @Column(name = "min_amount", precision = 19, scale = 4, nullable = false)
    private BigDecimal minAmount = BigDecimal.ZERO;

    // Comment: Null means no upper limit for this bracket
    @Column(name = "max_amount", precision = 19, scale = 4)
    private BigDecimal maxAmount;

    // Comment: FLAT, PERCENTAGE, or HYBRID
    @Column(name = "fee_model", length = 20, nullable = false)
    private FeeModel feeModel;

    @Builder.Default
    @Column(name = "flat_fee", precision = 19, scale = 4, nullable = false)
    private BigDecimal flatFee = BigDecimal.ZERO;

    // Comment: Stored as decimal ratio, e.g., 0.015000 for 1.5%
    @Builder.Default
    @Column(name = "percentage_fee", precision = 10, scale = 6, nullable = false)
    private BigDecimal percentageFee = BigDecimal.ZERO;

    @Column(name = "min_fee", precision = 19, scale = 4)
    private BigDecimal minFee;

    @Column(name = "max_fee", precision = 19, scale = 4)
    private BigDecimal maxFee;

    // Comment: Basis points markup applied on top of base FX rate (100 bps = 1.00%)
    @Builder.Default
    @Column(name = "fx_markup_bps", nullable = false)
    private int fxMarkupBps = 0;

    @Builder.Default
    @Column(name = "is_active", nullable = false)
    private boolean isActive = true;

    @Column(name = "created_at", updatable = false, nullable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    // Comment: Sets creation and initial update timestamps before first insert
    @PrePersist
    protected void onCreate() {
        Instant now = Instant.now();
        if (this.createdAt == null) {
            this.createdAt = now;
        }
        this.updatedAt = now;
        normalizeCodes();
    }

    // Comment: Updates timestamp and normalizes currency/enum strings before update
    @PreUpdate
    protected void onUpdate() {
        this.updatedAt = Instant.now();
        normalizeCodes();
    }

    // Comment: Ensures consistent uppercase formatting for matching queries
    private void normalizeCodes() {
        if (this.transactionType != null) {
            this.transactionType = this.transactionType.trim().toUpperCase();
        }
        if (this.sourceCurrency != null) {
            this.sourceCurrency = this.sourceCurrency.trim().toUpperCase();
        }
        if (this.targetCurrency != null) {
            this.targetCurrency = this.targetCurrency.trim().toUpperCase();
        }
    }

    public enum Channel {
        WALLET("wallet"),
        PAYSTACK("paystack"),
        FLUTTERWAVE("flutterwave"),
        ONAFRIQ("onafriq"),
        MOBILE_MONEY("mobile_money"),
        BANK("bank");

        private final String value;

        Channel(String value) {
            this.value = value;
        }

        public String getChannel() {
            return value;
        }
    }

    public enum FeeModel {
        FLAT("flat"),
        PERCENTAGE("percentage"),
        HYBRID("hybrid");

        private final String value;

        FeeModel(String value) {
            this.value = value;
        }

        public String getFeeModel() {
            return value;
        }
    }
}