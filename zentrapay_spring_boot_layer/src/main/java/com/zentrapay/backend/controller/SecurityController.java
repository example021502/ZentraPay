package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.dto.security.SecurityRequestDTOs;
import com.zentrapay.backend.dto.security.SecurityResponseDTOs;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import com.zentrapay.backend.services.settings.SettingsServices;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.jspecify.annotations.NonNull;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/security")
@RequiredArgsConstructor
public class SecurityController {
    private final SettingsServices settings;

    /// ====================================================
    /// -------- GETTING USER APP SETTINGS
    /// ====================================================
    @GetMapping("/settings")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.Settings>> getAllWalletAccounts(
            @CurrentUser @NonNull AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(settings.all(user.getUserId()), "Settings Retrieved."));
    }


    /// ====================================================
    /// -------- UPDATING USER APP SETTINGS
    /// ====================================================
    @PostMapping("/settings/update")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.Settings>> updateUserSettings(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.SettingsUpdateRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.update(user.getUserId(), req), "Settings Updated."));
    }


    /// ====================================================
    /// -------- UPDATING USER APP DARK MODE SETTINGS
    /// ====================================================
    @PostMapping("/settings/update/dark-mode")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.DarkModeResponse>> updateDarkMode(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.DarkModeRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.updateDarkMode(user.getUserId(), req), "Dark Mode Updated."));
    }

    /// ====================================================
    /// -------- UPDATING USER APP PUSH NOTIFICATIONS SETTINGS
    /// ====================================================
    @PostMapping("/settings/update/push-notifications")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.PushNotificationsResponse>> updatePushNotification(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.PushNotificationsRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.updatedPushNotifications(user.getUserId(), req), "Push Notifications Updated."));
    }

    /// ====================================================
    /// -------- UPDATING USER APP FRAUD ALERTS SETTINGS
    /// ====================================================
    @PostMapping("/settings/update/fraud-protection")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.FraudAlertsResponse>> updateFraudAlerts(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.FraudAlertsRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.updateFraudAlerts(user.getUserId(), req), "Fraud Alerts Updated."));
    }

    /// ====================================================
    /// -------- UPDATING USER APP FRAUD ALERTS SETTINGS
    /// ====================================================
    @PostMapping("/settings/update/biometric-authentication")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.BiometricResponse>> updateBiometricAuthentication(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.BiometricRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.updateBiometric(user.getUserId(), req), "Biometric Updated."));
    }

    /// ====================================================
    /// -------- UPDATING USER APP TRANSACTIONS ALERTS SETTINGS
    /// ====================================================
    @PostMapping("/settings/update/transactions-alerts")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.TransactionsAlertsResponse>> updateTransactionsAlerts(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.TransactionsAlertsRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.updateTransactionAlerts(user.getUserId(), req), "Transactions Alerts Updated."));
    }


    /// ====================================================
    /// -------- UPDATING USER APP TWO FACTOR AUTHENTICATION SETTINGS
    /// ====================================================
    @PostMapping("/settings/update/2fa")
    public ResponseEntity<ApiResponse<SecurityResponseDTOs.TwoFactorResponse>> updateTwoFactorAuthentication(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid SecurityRequestDTOs.TwoFactorRequest req
    ) {
        return ResponseEntity.ok(ApiResponse.success(settings.update2FactorAuthentication(user.getUserId(), req), "Two Factor Authentication Updated."));
    }


}