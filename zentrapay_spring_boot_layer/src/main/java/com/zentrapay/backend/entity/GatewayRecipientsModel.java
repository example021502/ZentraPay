package com.zentrapay.backend.entity;

import com.zentrapay.backend.service.common.Datatypes;
import jakarta.persistence.*;
import lombok.Data;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.time.LocalDateTime;
import java.util.UUID;

// Entity representing a saved payout recipient registered on an external payment gateway
@Entity
@Data
@Table(
        name = "gateway_recipients",
        // Prevent duplicate recipient records for the same user, gateway, currency, and destination account
        uniqueConstraints = @UniqueConstraint(
                name = "uk_gateway_recipients_user_gateway_currency_account",
                columnNames = {"user_id", "gateway", "institution_code", "account_identifier", "currency"}
        )
)
public class GatewayRecipientsModel {

    // Internal primary key for the recipient record
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    // Owner of the saved recipient in ZentraPay
    @Column(name = "user_id")
    private UUID userId;

    // External gateway provider where the recipient is registered
    @Enumerated(EnumType.STRING)
    @Column(name = "gateway", nullable = false)
    private Datatypes.Gateway gateway;

    // Payout rail type such as BANK or MOBILE_MONEY
    @Enumerated(EnumType.STRING)
    @Column(name = "payout_type", nullable = false, length = 32)
    private Datatypes.PayoutType payoutType;

    // Payout type name
    @Column(name = "institution_name")
    private String institutionName;

    // Bank code or mobile money operator code required for payout routing
    @Column(name = "institution_code", nullable = false, length = 32)
    private String institutionCode;

    // Bank code or mobile money operator code required for payout routing
    @Column(name = "rail_type", nullable = false, length = 32)
    private String railType;

    // ISO currency code (e.g., GHS, NGN) used when registering the recipient
    @Column(name = "currency", nullable = false, length = 3)
    private String currency;

    // Destination bank account number or mobile money phone number
    @Column(name = "account_identifier", nullable = false, length = 64)
    private String accountIdentifier;

    // Verified or registered account holder name
    @Column(name = "account_name", nullable = false, length = 150)
    private String accountName;

    // Gateway-issued recipient reference (e.g., Paystack recipient_code or Flutterwave beneficiary id)
    @Column(name = "gateway_recipient_code", nullable = false, length = 128)
    private String gatewayRecipientCode;

    // Timestamp when the recipient record was created
    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    // Timestamp when the recipient record was last updated
    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;
}
