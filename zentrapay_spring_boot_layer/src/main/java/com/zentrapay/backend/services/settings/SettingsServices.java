package com.zentrapay.backend.services.settings;

import com.zentrapay.backend.dto.security.SecurityRequestDTOs;
import com.zentrapay.backend.dto.security.SecurityResponseDTOs;
import com.zentrapay.backend.entity.SettingsModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.SettingsRepository;
import com.zentrapay.backend.services.users.UsersServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class SettingsServices {

    private final SettingsRepository settings;
    private final UsersServices usersServices;

    /// ==================================
    /// GETTING ALL APP SETTINGS
    /// ==================================
    @Transactional(readOnly = true)
    public SecurityResponseDTOs.Settings all(UUID userId) {
        checkUser(userId);
        return toSettings(settingsFor(userId));
    }

    /// =================================
    /// UPDATE SETTINGS
    /// =================================
    @Transactional
    public SecurityResponseDTOs.Settings update(UUID userId, SecurityRequestDTOs.SettingsUpdateRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        if (req.biometricEnabled() != null && !req.biometricEnabled().equals(s.isBiometricEnabled())) {
            s.setBiometricEnabled(req.biometricEnabled());
        }
        if (req.biometricType() != null && !req.biometricType().equals(s.getBiometricType())) {
            s.setBiometricType(req.biometricType());
        }
        if (req.twoFactorEnabled() != null && !req.twoFactorEnabled().equals(s.isTwoFactorEnabled())) {
            s.setTwoFactorEnabled(req.twoFactorEnabled());
        }
        if (req.twoFactorMethod() != null && !req.twoFactorMethod().equals(s.getTwoFactorMethod())) {
            s.setTwoFactorMethod(req.twoFactorMethod());
        }
        if (req.darkMode() != null && !req.darkMode().equals(s.isDarkMode())) {
            s.setDarkMode(req.darkMode());
        }
        if (req.pushNotification() != null && !req.pushNotification().equals(s.isPushNotificationsEnabled())) {
            s.setPushNotificationsEnabled(req.pushNotification());
        }
        if (req.transactionAlertsEnabled() != null && !req.transactionAlertsEnabled().equals(s.isTransactionAlertsEnabled())) {
            s.setTransactionAlertsEnabled(req.transactionAlertsEnabled());
        }
        return toSettings(settings.save(s));
    }

    /// =======================================
    /// --- UPDATED DARK MODE
    /// =======================================
    public SecurityResponseDTOs.DarkModeResponse updateDarkMode(UUID userId, SecurityRequestDTOs.DarkModeRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        s.setDarkMode(req.enabled());
        return new SecurityResponseDTOs.DarkModeResponse(settings.save(s).isDarkMode());
    }

    /// =======================================
    /// --- UPDATED PUSH NOTIFICATIONS
    /// =======================================
    public SecurityResponseDTOs.PushNotificationsResponse updatedPushNotifications(UUID userId, SecurityRequestDTOs.PushNotificationsRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        s.setPushNotificationsEnabled(req.enabled());
        return new SecurityResponseDTOs.PushNotificationsResponse(settings.save(s).isPushNotificationsEnabled());
    }

    /// =======================================
    /// --- UPDATED PUSH NOTIFICATIONS
    /// =======================================
    public SecurityResponseDTOs.FraudAlertsResponse updateFraudAlerts(UUID userId, SecurityRequestDTOs.FraudAlertsRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        s.setFraudProtectionEnabled(req.enabled());
        return new SecurityResponseDTOs.FraudAlertsResponse(settings.save(s).isFraudProtectionEnabled());
    }

    /// =======================================
    /// --- UPDATED BIOMETRIC AUTHENTICATION SETTINGS
    /// =======================================
    public SecurityResponseDTOs.BiometricResponse updateBiometric(UUID userId, SecurityRequestDTOs.BiometricRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        s.setBiometricEnabled(req.enabled());
        s.setBiometricType(req.method());
        s = settings.save(s);
        return new SecurityResponseDTOs.BiometricResponse(s.isBiometricEnabled(), s.getBiometricType());
    }

    /// =======================================
    /// --- UPDATED BIOMETRIC AUTHENTICATION SETTINGS
    /// =======================================
    public SecurityResponseDTOs.TransactionsAlertsResponse updateTransactionAlerts(UUID userId, SecurityRequestDTOs.TransactionsAlertsRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        s.setTransactionAlertsEnabled(req.enabled());
        return new SecurityResponseDTOs.TransactionsAlertsResponse(settings.save(s).isTransactionAlertsEnabled());
    }

    /// =======================================
    /// --- UPDATED BIOMETRIC AUTHENTICATION SETTINGS
    /// =======================================
    public SecurityResponseDTOs.TwoFactorResponse update2FactorAuthentication(UUID userId, SecurityRequestDTOs.TwoFactorRequest req) {
        checkUser(userId);
        SettingsModel s = settingsFor(userId);
        s.setTwoFactorEnabled(req.enabled());
        s.setTwoFactorMethod(req.method());
        s = settings.save(s);
        return new SecurityResponseDTOs.TwoFactorResponse(s.isTwoFactorEnabled(), s.getTwoFactorMethod());
    }

    /// =================================
    /// EXTRACTING SETTINGS BY USER ID
    /// =================================
    public SettingsModel settingsFor(UUID userId) {
        return settings.getSettingsByUserId(userId).orElseThrow(() -> new ResourceNotFoundException("Settings missing."));
    }

    /// =================================
    /// MAPPING APP SETTINGS TO DTO
    /// =================================
    private SecurityResponseDTOs.Settings toSettings(SettingsModel s) {
        return new SecurityResponseDTOs.Settings(
                s.isBiometricEnabled(),
                s.getBiometricType(),
                s.isTwoFactorEnabled(),
                s.getTwoFactorMethod(),
                s.isFraudProtectionEnabled(),
                s.isDarkMode(),
                s.isPushNotificationsEnabled(),
                s.isTransactionAlertsEnabled()
        );

    }

    /// ==================================
    /// CHECKING IF THE USER IS ACTIVE OR NOT
    /// ==================================
    private void checkUser(UUID userId) {
        if (usersServices.notActive(usersServices.userFor(userId).getStatus())) {
            throw new RuntimeException("Your account is not active.");
        }
    }
}