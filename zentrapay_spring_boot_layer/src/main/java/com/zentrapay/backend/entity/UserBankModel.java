// Always add inline comments for code readability and maintenance
package com.zentrapay.backend.entity;

import com.zentrapay.backend.services.common.Datatypes;
import jakarta.persistence.*;
import lombok.Data;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Locale;
import java.util.UUID;


// Stores external bank accounts linked by a user via open banking (e.g., AfriLink) for balance viewing and funding.
@Entity
@Data
@Table(
        name = "user_bank",
        uniqueConstraints = {
                // Prevents linking the exact same open-banking provider account multiple times.
                @UniqueConstraint(
                        name = "uk_user_bank_provider_account",
                        columnNames = {"provider", "provider_account_id"}
                )
        },
        indexes = {
                // Speeds up loading a user's linked bank accounts filtered by connection status.
                @Index(
                        name = "idx_user_bank_user_status",
                        columnList = "user_id, connection_status"
                )
        }
)
public class UserBankModel {

    // Primary identifier for the user's linked bank account record.
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", nullable = false, updatable = false)
    private UUID id;

    // Owner user ID who linked this external bank account.
    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    // Cached external account balance fetched from the open-banking provider (not an internal ledger balance).
    @Column(name = "balance", nullable = false, precision = 19, scale = 4)
    private BigDecimal balance = BigDecimal.ZERO;

    // Owner user ID who linked this external bank account.
    @Column(name = "currency_code", nullable = false, length = 3)
    private String currencyCode;

    // Last 4 digits of the linked bank account number for UI display.
    @Column(name = "last_digits", nullable = false, length = 4)
    private String lastDigits = "";

    // Open-banking link state (e.g., active, disconnected, reauth_required).
    @Enumerated(EnumType.STRING)
    @Column(name = "connection_status", nullable = false, length = 30)
    private Datatypes.UserBankConnectionStatus connectionStatus = Datatypes.UserBankConnectionStatus.ACTIVE;

    // Marks the user's primary linked bank account (enforced at DB level via partial unique index uq_user_bank_primary_per_user).
    @Column(name = "primary", nullable = false)
    private boolean primary = false;

    // Optional user-chosen nickname for the linked account (e.g., "Salary"); falls back to institution/bank name when null.
    @Column(name = "label", length = 120)
    private String label;

    // Open-banking aggregator/provider that verified the link (e.g., AFRILINK).
    @Column(name = "provider", nullable = false, length = 30, updatable = false)
    private Datatypes.Gateway provider = Datatypes.Gateway.AFRILINK;

    // Opaque account identifier assigned by the open-banking provider (e.g., AfriLink data.id).
    @Column(name = "provider_account_id", nullable = false, updatable = false)
    private String providerAccountId;

    // Provider-specific institution/bank identifier.
    @Column(name = "bank_code", nullable = false)
    private String bankCode;

    // Human-readable name of the external bank/institution.
    @Column(name = "bank_name", nullable = false)
    private String bankName;

    // Bank account classification reported by the provider (e.g., SAVINGS, CURRENT, CHECKING).
    @Column(name = "account_type")
    private String accountType;

    // ISO country code of the linked bank account.
    @Column(name = "country_code", length = 3)
    private String countryCode;

    // Timestamp when the user initially linked this bank account.
    @CreationTimestamp
    @Column(name = "linked_at", nullable = false, updatable = false)
    private LocalDateTime linkedAt;

    // Timestamp automatically updated when balance, status, or metadata changes.
    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    public void isUpdated() {
        setUpdatedAt(LocalDateTime.now());
    }


    public enum AccountType {
        SAVINGS("savings"),
        CURRENT("current"),
        CHECKING("checking"),
        MONEY_MARKET("money_market"),
        FIXED_DEPOSIT("fixed_deposit"),
        CERTIFICATE_OF_DEPOSIT("certificate_of_deposit"),
        RECURRING_DEPOSIT("recurring_deposit"),
        SALARY("salary"),
        FOREIGN_CURRENCY("foreign_currency"),
        ESCROW("escrow"),
        MOBILE_MONEY("mobile_money"),
        OTHER("other");

        private final String value;

        AccountType(String value) {
            this.value = value;
        }

        public String getAccountType() {
            return value;
        }

        // Comment: Safely maps external or user-supplied account type strings to enum constants
        public static AccountType fromValue(String raw) {
            if (raw == null || raw.isBlank()) {
                return OTHER;
            }
            String normalized = raw.trim()
                    .toLowerCase(Locale.ROOT)
                    .replace('-', '_')
                    .replace(' ', '_');
            return switch (normalized) {
                case "savings", "saving" -> SAVINGS;
                case "current", "currenct", "business_current" -> CURRENT;
                case "checking", "cheque" -> CHECKING;
                case "money_market", "mma" -> MONEY_MARKET;
                case "fixed_deposit", "fd", "time_deposit" -> FIXED_DEPOSIT;
                case "certificate_of_deposit", "cd" -> CERTIFICATE_OF_DEPOSIT;
                case "recurring_deposit", "rd" -> RECURRING_DEPOSIT;
                case "salary" -> SALARY;
                case "foreign_currency", "fca", "domiciliary", "nre", "nro", "fcnr" -> FOREIGN_CURRENCY;
                case "escrow", "trust" -> ESCROW;
                case "mobile_money", "momo", "mpesa" -> MOBILE_MONEY;
                default -> OTHER;
            };
        }
    }

}
