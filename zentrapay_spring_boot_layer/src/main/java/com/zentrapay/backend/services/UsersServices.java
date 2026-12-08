package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.user.*;
import com.zentrapay.backend.dto.user.requests.UserProfileUpdateRequest;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.LoginHistoryModel;
import com.zentrapay.backend.entity.SecuritySettingsModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.LoginHistoryRepository;
import com.zentrapay.backend.repository.SecuritySettingsRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.security.AttemptLimiter;
import com.zentrapay.backend.security.JwtService;
import com.zentrapay.backend.services.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.services.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.services.common.Datatypes;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Locale;
import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class UsersServices {

    private final UserRepository users;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final LoginHistoryRepository loginHistoryRepository;
    private final SecuritySettingsRepository securitySettingsRepository;
    private final AccountsServices accountsServices;
    private final PinService pinService;
    private final AttemptLimiter attemptLimiter;
    private final CountriesServices countriesServices;
    private final CurrenciesServices currenciesServices;
    private final KycDocumentsServices kycDocumentsServices;
    private final UserProfileServices userProfileServices;

    @Value("${app.password.pepper}")
    private String passwordPepper;

    @Value("${app.pin.pepper}")
    private String pinPepper;

    // ========================================================================
    // REGISTER - the user, their profile and settings, and an account in the
    // currency of their country, all together or not at all
    // ========================================================================
    @Transactional
    public usersAuthResponse register(RegisterRequestDTO req, HttpServletRequest httpRequest) {
        String email = req.email().trim().toLowerCase(Locale.ROOT);
        String phone = req.phoneNumber().trim();
        if (!Boolean.TRUE.equals(req.termsConsent())) {
            throw new IllegalArgumentException("Please accept the Terms of use to continue");
        }
        if (users.existsByEmailIgnoreCase(email)) {
            throw new IllegalArgumentException("Email already taken");
        }
        if (users.existsByPhoneNumber(phone)) {
            throw new IllegalArgumentException("Phone number already taken");
        }
        // The country must be one we support right now, and so must its currency
        String country = countriesServices.requireSupportCountry(req.countryCode()).getCode().toUpperCase(Locale.ROOT);
        String currency = currenciesServices.requireSupportedCurrency(currenciesServices.localCurrency(country));

        UserModel user = new UserModel();
        user.setFirstName(req.firstName().trim());
        user.setLastName(req.lastName().trim());
        user.setEmail(email);
        user.setPhoneNumber(phone);
        user.setCountryCode(country);
        user.setPasswordHash(passwordEncoder.encode(req.password() + passwordPepper));
        user.setTransactionPinHash(passwordEncoder.encode(req.pin() + pinPepper));
        user.setUserType(Datatypes.UserType.APP_USER);
        user.setStatus(Datatypes.UserStatus.ACTIVE);
        user = users.saveAndFlush(user);

        userProfileServices.initializeProfile(user.getId(), country);
        SecuritySettingsModel settings = new SecuritySettingsModel();
        settings.setUserId(user.getId());
        securitySettingsRepository.save(settings);
        accountsServices.createDefaultFiatAccount(user, currency);

        recordLogin(user.getId(), httpRequest, true);
        log.info("Registered user {} in {}", user.getId(), country);
        return authResponse(user);
    }

    // ========================================================================
    // LOGIN - records a LoginHistory row for every attempt, success or failure.
    // (Not one big @Transactional: the "failed attempt" row must survive the exception we throw.)
    // ========================================================================
    public usersAuthResponse login(LoginRequestDTO req, HttpServletRequest httpRequest) {
        if (req.email().isBlank() && req.phoneNumber().isBlank()) {
            throw new IllegalArgumentException("Either email or phone number is required to continue");
        }
        // Guess protection is keyed on what the caller typed (not on whether the account exists),
        // so the lock looks the same for real and made-up accounts. The email wins when both are sent
        boolean byEmail = !req.email().isBlank();
        String limitKey = "login:" + (byEmail ? req.email().toLowerCase(Locale.ROOT) : req.phoneNumber());
        attemptLimiter.requireNotLocked(limitKey);

        UserModel user = (byEmail ? users.findByEmailIgnoreCase(req.email()) : users.findByPhoneNumber(req.phoneNumber()))
                .orElseGet(() -> {
                    attemptLimiter.recordFailure(limitKey);
                    log.warn("Login attempt for an unknown account");
                    throw new IllegalArgumentException("Invalid credentials");
                });

        if (!passwordEncoder.matches(req.password() + passwordPepper, user.getPasswordHash())) {
            attemptLimiter.recordFailure(limitKey);
            recordLogin(user.getId(), httpRequest, false);
            log.info("Login failed - invalid credentials for user {}", user.getId());
            throw new IllegalArgumentException("Invalid credentials");
        }
        attemptLimiter.recordSuccess(limitKey);
        if (user.getStatus() != Datatypes.UserStatus.ACTIVE) {
            recordLogin(user.getId(), httpRequest, false);
            throw new IllegalArgumentException("Your account is " + user.getStatus().name().toLowerCase()
                    + ". Please contact support.");
        }

        recordLogin(user.getId(), httpRequest, true);
        return authResponse(user);
    }

    // ========================================================================
    // REFRESH - a new token for an expired (but correctly signed) one
    // ========================================================================
    public usersAuthResponse refresh(String authorizationHeader) {
        if (authorizationHeader == null || !authorizationHeader.startsWith("Bearer ")) {
            throw new IllegalArgumentException("Missing or malformed Authorization header");
        }
        io.jsonwebtoken.Claims claims;
        try {
            claims = jwtService.parseAllowExpired(authorizationHeader.substring(7));
        } catch (io.jsonwebtoken.JwtException | IllegalArgumentException e) {
            throw new IllegalArgumentException("Invalid token");
        }
        // An old token may only be refreshed for 30 days after it expired
        if (claims.getExpiration() != null
                && claims.getExpiration().toInstant().isBefore(java.time.Instant.now().minus(30, java.time.temporal.ChronoUnit.DAYS))) {
            throw new IllegalArgumentException("Session expired, please log in again");
        }
        UserModel user = users.findById(UUID.fromString(claims.getSubject()))
                .orElseThrow(() -> new IllegalArgumentException("Invalid token"));
        if (user.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("Your account is " + user.getStatus().name().toLowerCase()
                    + ". Please contact support.");
        }
        return authResponse(user);
    }

    // ========================================================================
    // PIN VERIFY - used before sensitive actions in the app
    // ========================================================================
    public boolean verifyPin(UUID userId, String pin) {
        return pinService.matches(requireUser(userId), pin);
    }

    // Everything the receive-QR payload needs. The zentag is that of the account in the asked currency,
    // falling back to the default account
    @Transactional(readOnly = true)
    public UserQRInfo getQRInfo(UUID userId, String currencyCode) {
        UserModel user = requireUser(userId);
        String zentag = accountsServices.findAccount(userId, currencyCode)
                .or(() -> accountsServices.findAccount(userId,
                        currenciesServices.localCurrency(user.getCountryCode())))
                .map(AccountsModel::getZentag)
                .orElse("");
        return new UserQRInfo(user.getId(), user.getEmail(), user.getFirstName(), user.getLastName(),
                user.getPhoneNumber(), user.getCountryCode(), zentag, user.getUserType());
    }

    // =================================================================================
    //    ---------- GETTING THE USER INFORMATION (USER, PROFILE AND KYC DOCUMENTS)
    // =================================================================================
    // The profile and verification state; null for an account that has neither
    @Transactional(readOnly = true)
    public UserInformationResponseDTO getMe(UUID userId) {
        UserDTO user = MapTOUserDTO(userFor(userId));
        UserProfileDTO profile = userProfileServices.MapProfileToDTO(userProfileServices.getProfile(userId));
        KYCDocumentsDTO documents = kycDocumentsServices.MapDocumentToDTO(kycDocumentsServices.getDocument(userId));
        return new UserInformationResponseDTO(
                user,
                profile,
                documents
        );
    }

    // ========================================================================
    // GET THE USER INFORMATION
    // ========================================================================
    @Transactional(readOnly = true)
    public UserModel userFor(UUID userId) {
        return users.findById(userId).orElseThrow(() -> new RuntimeException("User not found."));
    }

    public void isUserActive(Datatypes.UserStatus status) {
        if (status != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalCallerException("You Zentrapay account is currently " + status + ". Please contact support and resolve the issue.");
        }
    }

    public UserDTO MapTOUserDTO(UserModel user) {
        return new UserDTO(
                user.getId(),
                user.getFirstName(),
                user.getLastName(),
                user.getEmail(),
                user.getPhoneNumber(),
                user.getCountryCode(),
                user.getCreatedAt(),
                user.getStatus(),
                user.getUserType(),
                user.getKycTier()
        );
    }


    // ========================================================================
    // UPDATES - account fields, profile and identity details. Never changes the tier
    @Transactional
    public void updateMe(UUID userId, UserProfileUpdateRequest req) {
        UserModel user = requireUser(userId);
        if (notBlank(req.firstName()) && !req.firstName().trim().equalsIgnoreCase(user.getFirstName())) {
            user.setFirstName(req.firstName().trim());
        }
        if (notBlank(req.lastName()) && !req.lastName().trim().equalsIgnoreCase(user.getLastName())) {
            user.setLastName(req.lastName().trim());
        }
        if (notBlank(req.email()) && !req.email().trim().equalsIgnoreCase(user.getEmail())) {
            String email = req.email().trim().toLowerCase(Locale.ROOT);
            user.setEmail(email);
        }
        if (notBlank(req.phoneNumber())) {
            if (!user.getCountryCode().equalsIgnoreCase(req.countryCode())) {
                throw new IllegalArgumentException("Only phone numbers for your country ("
                        + countriesServices.countryFor(user.getCountryCode()) + ") are valid");
            }

            if (!req.phoneNumber().trim().equals(user.getPhoneNumber())) {
                user.setPhoneNumber(req.phoneNumber());
            }
        }
        users.save(user);

        kycDocumentsServices.updateDocuments(
                userId,
                req.documentType(),
                req.documentNumber(),
                req.documentExpirationDate(),
                req.documentIssuingCountryCode(),
                req.frontImageUrl(),
                req.backImageUrl(),
                req.selfieImageUrl()
        );
        userProfileServices.updateProfile(
                userId,
                req.dateOfBirth(),
                req.addressLine1(),
                req.addressLine2(),
                req.cityName(),
                req.stateOrRegion(),
                req.postalCode(),
                req.occupationTitle()
        );

    }

    // ========================================================================
    // Helpers
    // ========================================================================

    private UserModel requireUser(UUID userId) {
        return users.findById(userId).orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    // The token + identity returned by register / login / refresh
    private usersAuthResponse authResponse(UserModel user) {
        String token = jwtService.generateToken(user.getId(), user.getEmail(), user.getPhoneNumber(),
                user.getCountryCode(), user.getUserType(), user.getFirstName(), user.getLastName());
        return new usersAuthResponse(token, user.getId(), user.getEmail(), user.getFirstName(), user.getLastName());
    }

    private void recordLogin(UUID userId, HttpServletRequest httpRequest, boolean success) {
        LoginHistoryModel entry = new LoginHistoryModel();
        entry.setUserId(userId);
        entry.setSuccess(success);
        if (httpRequest != null) {
            entry.setIpAddress(resolveClientIp(httpRequest));
            String userAgent = httpRequest.getHeader("User-Agent");
            entry.setDeviceInfo(userAgent != null ? userAgent.substring(0, Math.min(userAgent.length(), 200)) : null);
        }
        loginHistoryRepository.save(entry);
    }

    private static String resolveClientIp(HttpServletRequest request) {
        String forwardedFor = request.getHeader("X-Forwarded-For");
        if (forwardedFor != null && !forwardedFor.isBlank()) {
            return forwardedFor.split(",")[0].trim();
        }
        return request.getRemoteAddr();
    }

    private static boolean notBlank(String s) {
        return s != null && !s.isBlank();
    }

    private static UserDTO toUserDTO(UserModel u) {
        return new UserDTO(u.getId(), u.getFirstName(), u.getLastName(), u.getEmail(), u.getPhoneNumber(),
                u.getCountryCode(), u.getCreatedAt(), u.getStatus(), u.getUserType(), u.getKycTier());
    }
}
