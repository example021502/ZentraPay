package com.zentrapay.backend.dto.security;


import com.zentrapay.backend.services.common.Datatypes;

public class SecurityResponseDTOs {

    /// =============================================================
    /// --------------- USER ALL APP SETTINGS RESPONSE
    /// =============================================================
    public record Settings(
            boolean biometricEnabled,
            Datatypes.BiometricType biometricType,
            boolean twoFactorEnabled,
            String twoFactorMethod,
            boolean fraudProtectionEnabled,
            boolean darkMode,
            boolean pushNotification,
            boolean transactionAlertsEnabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP DARK MODE SETTINGS RESPONSE
    /// =============================================================
    public record DarkModeResponse(
            boolean darkMode
    ) {
    }

    /// =============================================================
    /// --------------- USER APP 2 FACTOR AUTHENTICATION SETTINGS RESPONSE
    /// =============================================================
    public record TwoFactorResponse(
            boolean twoFactorEnabled,
            String twoFactorMethod
    ) {
    }

    /// =============================================================
    /// --------------- USER APP FRAUD ALERTS SETTINGS RESPONSE
    /// =============================================================
    public record FraudAlertsResponse(
            boolean fraudProtectionEnabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP FRAUD ALERTS SETTINGS RESPONSE
    /// =============================================================
    public record TransactionsAlertsResponse(
            boolean transactionAlertsEnabled
    ) {
    }

    /// =============================================================
    /// --------------- USER APP FRAUD ALERTS SETTINGS RESPONSE
    /// =============================================================
    public record BiometricResponse(
            boolean biometricEnabled,
            Datatypes.BiometricType biometricType
    ) {
    }

    /// =============================================================
    /// --------------- USER APP PUSH NOTIFICATIONS SETTINGS RESPONSE
    /// =============================================================
    public record PushNotificationsResponse(
            boolean pushNotificationsEnabled
    ) {
    }

}
