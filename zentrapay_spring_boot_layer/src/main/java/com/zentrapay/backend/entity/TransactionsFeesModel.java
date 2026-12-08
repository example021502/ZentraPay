// Comment: JPA entity storing fee breakdown, party/transfer metadata, and settlement status for transactions
package com.zentrapay.backend.entity;

import com.zentrapay.backend.services.common.Datatypes;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "transaction_fees")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TransactionsFeesModel {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    @Column(name = "txn_id", nullable = false)
    private UUID txnId;

    @Column(name = "txn_reference", nullable = false, length = 100)
    private String txnReference;

    @Column(name = "idempotency_key", nullable = false, unique = true, length = 128)
    private String idempotencyKey;

    @Column(name = "sender_account_identifier")
    private String senderAccountIdentifier;

    @Column(name = "sender_currency_code", nullable = false, length = 3)
    private String senderCurrencyCode;

    @Column(name = "sender_country_code", nullable = false, length = 3)
    private String senderCountryCode;

    @Column(name = "receiver_account_identifier")
    private String receiverAccountIdentifier;

    @Column(name = "receiver_currency_code", nullable = false, length = 3)
    private String receiverCurrencyCode;

    @Column(name = "receiver_country_code", nullable = false, length = 3)
    private String receiverCountryCode;

    @Enumerated(EnumType.STRING)
    @Column(name = "payout_type", length = 32)
    private Datatypes.PayoutType payoutType;

    @Column(name = "institution_name", length = 150)
    private String institutionName;

    @Column(name = "institution_code", length = 64)
    private String institutionCode;

    @Column(name = "transfer_amount", nullable = false, precision = 19, scale = 4)
    private BigDecimal transferAmount;

    @Column(name = "total_fee", nullable = false, precision = 19, scale = 4)
    @Builder.Default
    private BigDecimal totalFee = BigDecimal.ZERO;

    @Column(name = "gateway_fee", nullable = false, precision = 19, scale = 4)
    @Builder.Default
    private BigDecimal gatewayFee = BigDecimal.ZERO;

    @Column(name = "platform_fee", nullable = false, precision = 19, scale = 4)
    @Builder.Default
    private BigDecimal platformFee = BigDecimal.ZERO;

    @Column(name = "gross_debit_amount", precision = 19, scale = 4)
    private BigDecimal grossDebitAmount;

    @Column(name = "fee_payer", nullable = false, length = 24)
    @Builder.Default
    private String feePayer = "SENDER";

    @Column(name = "feeRuleId", nullable = false)
    private UUID feeRuleId;

    @Enumerated(EnumType.STRING)
    @Column(name = "gateway", nullable = false)
    private Datatypes.Gateway gateway;

    @Column(name = "gateway_reference")
    private String gatewayReference;

    @Column(name = "status", nullable = false)
    @Builder.Default
    private Datatypes.TransactionStatus status = Datatypes.TransactionStatus.INITIATED;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    public void isUpdated() {
        setUpdatedAt(LocalDateTime.now());
    }
}