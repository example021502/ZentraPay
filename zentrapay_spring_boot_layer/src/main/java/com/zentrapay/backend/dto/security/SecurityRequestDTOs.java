package com.zentrapay.backend.dto.security;


import com.zentrapay.backend.services.common.Datatypes;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public class SecurityRequestDTOs {
    /// =============================================================
    /// --------------- USER APP UPDATE SETTINGS REQUEST
    /// =============================================================
    public record SettingsUpdateRequest(
            Boolean biometricEnabled,
            Datatypes.BiometricType biometricType,
            Boolean twoFactorEnabled,
            String twoFactorMethod,
            Boolean fraudProtectionEnabled,
            Boolean darkMode,
            Boolean pushNotification,
            Boolean transactionAlertsEnabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP DARK MODE SETTINGS REQUEST
    /// =============================================================
    public record DarkModeRequest(
            @NotNull(message = "Mode missing.")
            boolean enabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP 2 FACTOR AUTHENTICATION SETTINGS REQUEST
    /// =============================================================
    public record TwoFactorRequest(
            @NotNull(message = "Value missing.")
            boolean enabled,
            @NotBlank(message = "Method missing.")
            String method
    ) {
    }

    /// =============================================================
    /// --------------- USER APP FRAUD ALERTS SETTINGS REQUEST
    /// =============================================================
    public record FraudAlertsRequest(
            @NotNull(message = "Value missing.")
            boolean enabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP FRAUD ALERTS SETTINGS REQUEST
    /// =============================================================
    public record TransactionsAlertsRequest(
            @NotNull(message = "Value missing.")
            boolean enabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP FRAUD ALERTS SETTINGS REQUEST
    /// =============================================================
    public record BiometricRequest(
            @NotNull(message = "Value missing.")
            boolean enabled,
            @NotNull(message = "Method missing.")
            Datatypes.BiometricType method
    ) {
    }

    /// =============================================================
    /// --------------- USER APP PUSH NOTIFICATIONS SETTINGS REQUEST
    /// =============================================================
    public record PushNotificationsRequest(
            @NotNull(message = "Value missing.")
            boolean enabled
    ) {
    }


}
