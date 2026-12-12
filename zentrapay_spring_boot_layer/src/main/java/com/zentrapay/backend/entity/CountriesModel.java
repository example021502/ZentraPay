package com.zentrapay.backend.entity;

import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import com.zentrapay.backend.services.common.Datatypes;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Canonical mapping of {@code gateway_countries} - the ONLY reference table for places and money.
 * It contains the countries the connected gateways (Paystack / Flutterwave / Onafriq) support, kept
 * fresh by the scheduled {@code GatewayDirectorySyncService}. ISO 3166-1 alpha-2 country code is the
 * natural key.
 * <p>
 * currency, and a cross-border payment to this country arrives in it. There is no separate currencies table.
 */
@Entity
@Data
@Table(name = "countries")
public class CountriesModel {
    @Id
    @Column(name = "code", nullable = false, length = 3)
    private String code;

    @Column(name = "name", nullable = false, length = 80)
    private String name;

    @Column(name = "default_currency", nullable = false, length = 3)
    private String defaultCurrency;

    @Column(name = "dial_code", length = 6)
    private String dialCode;

    @Enumerated(EnumType.STRING)
    @Column(name = "gateway", length = 20)
    private Datatypes.Gateway gateway;

    @Column(name = "active", nullable = false)
    private boolean active;

    @org.hibernate.annotations.CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @org.hibernate.annotations.UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;
}
