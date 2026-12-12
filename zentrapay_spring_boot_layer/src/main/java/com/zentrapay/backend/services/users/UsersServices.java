package com.zentrapay.backend.services.users;

import com.zentrapay.backend.dto.user.*;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.*;
import com.zentrapay.backend.security.AttemptLimiter;
import com.zentrapay.backend.security.JwtService;
import com.zentrapay.backend.services.Providers.BanksServices;
import com.zentrapay.backend.services.Providers.BillProvidersServices;
import com.zentrapay.backend.services.Providers.MobileMoneyProvidersServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Utils;
import com.zentrapay.backend.services.countries.CountriesServices;
import com.zentrapay.backend.services.notifications.NotificationsServices;
import com.zentrapay.backend.services.profile.ProfileServices;
import com.zentrapay.backend.services.userDocuments.KYCDocumentsServices;
import com.zentrapay.backend.services.wallet.CurrenciesServices;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.lang.module.ResolutionException;
import java.math.BigDecimal;
import java.util.List;
import java.util.Locale;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Stream;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class UsersServices {

    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final AttemptLimiter attemptLimiter;
    private final CountriesServices countriesServices;
    private final CurrenciesServices currenciesServices;
    private final KYCDocumentsServices kycDocumentsServices;
    private final NotificationsServices notificationsServices;
    private final ProfileServices profileServices;
    private final BanksServices banksServices;
    private final MobileMoneyProvidersServices mobileMoneyProvidersServices;
    private final BillProvidersServices billProvidersServices;

    private final UsersRepository users;
    private final LoginHistoryRepository loginHistoryRepository;
    private final SettingsRepository settings;
    private final AccountsRepository accounts;
    private final TransactionsRepository transactions;
    private final BanksRepository banks;
    private final MobileMoneyProviderRepository momos;

    @Value("${app.password.pepper}")
    private String passwordPepper;

    @Value("${app.pin.pepper}")
    private String pinPepper;

    // ========================================================================
    // REGISTER - the user, their profile and settings, and an account in the
    // currency of their country, all together or not at all
    // ========================================================================
    @Transactional
    public UsersResponseDTOs.usersAuthResponse register(UsersRequestDTOs.RegisterRequestDTO req, HttpServletRequest httpRequest) {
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
        CountriesModel country = countriesServices.countryFor(req.countryCode());
        String currency = currenciesServices.currencyFor(country.getDefaultCurrency()).getCode();

        UserModel user = new UserModel();
        user.setFirstName(req.firstName().trim());
        user.setLastName(req.lastName().trim());
        user.setEmail(email);
        user.setPhoneNumber(phone);
        user.setCountryCode(country.getCode().toUpperCase(Locale.ROOT));
        user.setPasswordHash(passwordEncoder.encode(req.password() + passwordPepper));
        user.setTransactionPinHash(passwordEncoder.encode(req.pin() + pinPepper));
        user.setUserType(Datatypes.UserType.APP_USER);
        user.setStatus(Datatypes.UserStatus.ACTIVE);
        user = users.saveAndFlush(user);

        profileServices.initializeProfile(user.getId(), country.getCode());
        initializeSettings(user.getId());
        initializeAccounts(
                user.getId(),
                currency,
                user.getPhoneNumber(),
                user.getEmail()
        );

        recordLogin(user.getId(), httpRequest, true);
        log.info("Registered user {} in {}", user.getId(), country);
        return authResponse(user);
    }

    /// =========================================
    /// ------- INITIALIZING USER APP SETTINGS
    /// =========================================
    @Transactional
    private void initializeSettings(UUID userId) {
        SettingsModel s = new SettingsModel();
        s.setUserId(userId);
        settings.save(s);
    }

    /// =======================================
    /// INITIALIZING USER WALLET ACCOUNTS
    /// =======================================
    @Transactional
    public void initializeAccounts(
            UUID userId,
            String currencyCode,
            String phoneNumber,
            String email
    ) {
        AccountsModel a = new AccountsModel();
        a.setId(userId);
        a.setZentag(Utils.getZentag(currencyCode, "Default_Account"));
        a.setCurrencyCode(currencyCode);
        a.setStatus(Datatypes.AccountStatus.ACTIVE);
        a.setAccountType(Datatypes.AccountTypes.USER);
        a.setPhoneNumber(phoneNumber);
        a.setLabel("Default Account");
        a.setEmail(email);
        a.setBalance(BigDecimal.ZERO);
        a.setDefault(true);
        a.setVersion(1L);
        accounts.save(a);
        /// CRYPTO ACCOUNTS TO BE IMPLEMENTED LATER...
    }

    // ========================================================================
    // LOGIN - records a LoginHistory row for every attempt, success or failure.
    // (Not one big @Transactional: the "failed attempt" row must survive the exception we throw.)
    // ========================================================================
    public UsersResponseDTOs.usersAuthResponse login(UsersRequestDTOs.LoginRequestDTO req, HttpServletRequest httpRequest) {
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
    public UsersResponseDTOs.usersAuthResponse refresh(String authorizationHeader) {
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

    /// ========================================================================
    /// PIN VERIFY - used before sensitive actions in the app ==== OVERLOADED
    /// ========================================================================
    public void verifyPin(UUID userId, String pin) {
        UserModel user = userFor(userId);
        boolean pass = passwordEncoder.matches(pin + pinPepper, user.getTransactionPinHash());
        if (!pass) {
            throw new IllegalArgumentException("Invalid Pin");
        }
    }

    public void verifyPin(UserModel user, String pin) {
        boolean pass = passwordEncoder.matches(pin + pinPepper, user.getTransactionPinHash());
        if (!pass) {
            throw new IllegalArgumentException("Invalid Pin");
        }
    }

    // Everything the receive-QR payload needs. The zentag is that of the account in the asked currency,
    // falling back to the default account
    @Transactional(readOnly = true)
    public UsersResponseDTOs.UserQRInfo getQRInfo(UUID userId, String currencyCode) {
        UserModel user = userFor(userId);
        String zentag = getWalletAccount(userId, currencyCode).getZentag();
        return new UsersResponseDTOs.UserQRInfo(user.getId(), user.getEmail(), user.getFirstName(), user.getLastName(),
                user.getPhoneNumber(), user.getCountryCode(), zentag, user.getUserType());
    }

    /// GETTING THE WALLET ACCOUNT.....
    @Transactional(readOnly = true)
    private AccountsModel getWalletAccount(UUID userId, String currencyCode) {
        return accounts.findByUserIdAndCurrencyCodeIgnoreCase(userId, currencyCode)
                .orElseThrow(() -> new ResourceNotFoundException("Account not found."));
    }

    /// =================================================================================
    ///    ---------- GETTING THE USER INFORMATION (USER, PROFILE AND KYC DOCUMENTS)
    /// =================================================================================
    /// The profile and verification state; null for an account that has neither
    @Transactional(readOnly = true)
    public UsersResponseDTOs.UserInformationResponseDTO getMe(UUID userId) {
        UsersResponseDTOs.UserDTO user = toUserDTO(userFor(userId));
        UsersResponseDTOs.UserProfileDTO profile = mapProfileToDTO(profileServices.profileFor(userId));
        List<UsersResponseDTOs.KYCDocumentsDTO> documents = kycDocumentsServices.documentsFor(userId).stream()
                .map(this::mapDocumentToDTO).toList();
        return new UsersResponseDTOs.UserInformationResponseDTO(
                user,
                profile,
                documents
        );
    }

    /// ========================================================================
    /// GET THE USER INFORMATION
    /// ========================================================================
    @Transactional(readOnly = true)
    public UserModel userFor(UUID userId) {
        return users.findById(userId).orElseThrow(() -> new RuntimeException("You are not in the system."));
    }

    /// ========================================================================
    /// CHECK USER ACTIVENESS
    /// ========================================================================
    @Transactional(readOnly = true)
    public boolean notActive(Datatypes.UserStatus status) {
        return !Datatypes.UserStatus.ACTIVE.equals(status);
    }


    // ========================================================================
    // UPDATES - account fields, profile and identity details. Never changes the tier
    @Transactional
    public void updateMe(UUID userId, UsersRequestDTOs.UserProfileUpdateRequest req) {
        UserModel user = userFor(userId);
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

            if (notBlank(req.phoneNumber()) && !req.phoneNumber().trim().equals(user.getPhoneNumber())) {
                user.setPhoneNumber(req.phoneNumber());
            }
        }
        users.save(user);
        boolean sameDocument = kycDocumentsServices.checkSameDocument(userId, req.resolveDocumentType(), req.documentNumber());
        if (sameDocument) {
            notificationsServices.newNote(
                    userId,
                    "KYC Document update failed.",
                    "Your kyc document failed to update. The kyc document matches with the old document. Please upload a different valid kyc document. KYC document information were discarded. How ever this will not affect your profile update information if you updated any.",
                    Datatypes.NotificationTypes.KYC_UPDATE,
                    null
            );
        } else {
            kycDocumentsServices.updateDocuments(
                    userId,
                    req.resolveDocumentType(),
                    req.documentNumber(),
                    req.documentExpirationMonth(),
                    req.documentExpirationYear(),
                    req.documentIssuingCountryCode(),
                    req.frontImageUrl(),
                    req.backImageUrl(),
                    req.selfieImageUrl()
            );
        }

        profileServices.updateProfile(
                userId,
                req.dateOfBirth(),
                req.addressLine1(),
                req.addressLine2(),
                req.cityName(),
                req.stateOrRegion(),
                req.postalCode(),
                req.occupationTitle()
        );

        notificationsServices.newNote(
                userId,
                "Profile updated.",
                "Profile updated successfully. Please refresh the App",
                Datatypes.NotificationTypes.SYSTEM,
                null
        );
    }

    // The token + identity returned by register / login / refresh
    private UsersResponseDTOs.usersAuthResponse authResponse(UserModel user) {
        String token = jwtService.generateToken(user.getId(), user.getEmail(), user.getPhoneNumber(),
                user.getCountryCode(), user.getUserType(), user.getFirstName(), user.getLastName());
        return new UsersResponseDTOs.usersAuthResponse(token, user.getId(), user.getEmail(), user.getFirstName(), user.getLastName());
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

    private boolean notBlank(String s) {
        return s != null && !s.isBlank();
    }

    /// ========================================================
    /// ------------ MAPPING TO USER DTO
    /// ========================================================
    private UsersResponseDTOs.UserDTO toUserDTO(UserModel u) {
        return new UsersResponseDTOs.UserDTO(
                u.getId(),
                u.getFirstName(),
                u.getLastName(),
                u.getEmail(),
                u.getPhoneNumber(),
                u.getCountryCode(),
                u.getCreatedAt(),
                u.getStatus(),
                u.getUserType(),
                u.getKycTier()
        );
    }

    private UsersResponseDTOs.UserProfileDTO mapProfileToDTO(ProfilesModel p) {
        return new UsersResponseDTOs.UserProfileDTO(
                p.getDateOfBirth(),
                p.getCountryCode(),
                p.getAddress1(),
                p.getAddress2(),
                p.getCityName(),
                p.getStateOrRegion(),
                p.getPostalCode(),
                p.getOccupationTitle(),
                p.getAntiMoneyLaunderingStatus(),
                p.isPoliticallyExposedPerson(),
                p.getRiskScoreLevel(),
                p.getCreatedAt(),
                p.getUpdatedAt()
        );
    }

    private UsersResponseDTOs.KYCDocumentsDTO mapDocumentToDTO(KYCDocumentModel d) {
        // Comment: Maps a KYC document entity instance d into UsersResponseDTOs.KYCDocumentsDTO
        return new UsersResponseDTOs.KYCDocumentsDTO(
                d.getId(),
                d.getVerificationId(),
                d.getDocumentType(),
                d.getDocumentNumber(),
                d.getDocumentIssuingCountry(),
                d.getDocumentExpirationMonth(),
                d.getDocumentExpirationYear(),
                d.getKycStatus(),
                d.getFrontImageUrl(),
                d.getBackImageUrl(),
                d.getSelfieImageUrl(),
                d.getRejectionReason(),
                d.getKycReviewedAt(),
                d.getKycReviewedBy(),
                d.getKycReviewNote(),
                d.getVersion(),
                d.getSubmittedAt(),
                d.getUpdatedAt()
        );
    }

    /// ===================================================
    /// -------- SEARCHING CONTACTS FOR SENDING MONEY
    /// ===================================================
    public UsersResponseDTOs.SearchedContacts searchContacts(UUID userId, boolean domestic, String query) {
        verifyUser(userId);
        String countryCode = userFor(userId).getCountryCode();
        List<UsersResponseDTOs.UserDTO> _users = users.searchAppUsersByQuery(query.toLowerCase(Locale.ROOT), domestic, countryCode).stream().map(this::toUserDTO).toList();
        List<UsersResponseDTOs.Provider> banks = banksServices.searchBanks(query, domestic, countryCode);
        List<UsersResponseDTOs.Provider> billProviders = billProvidersServices.searchBillProviders(query, domestic, countryCode);
        List<UsersResponseDTOs.Provider> momos = mobileMoneyProvidersServices.searchMobileMoneyProvider(query, domestic, countryCode);
        return new UsersResponseDTOs.SearchedContacts(_users, Stream.of(banks, momos, billProviders)
                .filter(Objects::nonNull)
                .flatMap(List::stream)
                .toList());

    }

    /// ===================================================
    /// -------- SEARCHING CONTACTS FOR SENDING MONEY
    /// ===================================================
    public UsersResponseDTOs.SearchedContact searchContact(UUID userId, UUID txnId) {
        verifyUser(userId);
        TransactionModel txn = transactionFor(txnId);
        Datatypes.TransactionType transactionType = txn.getTransactionType();
        UUID receiverId = txn.getReceiverId();
        String institutionName = txn.getInstitutionName();
        String institutionCode = txn.getInstitutionCode();
        return switch (transactionType) {
            case P2P_TRANSFER -> getUser(receiverId);
            case WITHDRAWAL -> getExternalRecipient(institutionName, institutionCode);
            default -> throw new ResolutionException("Invalid Transaction type.");
        };

    }

    /// =====================================================
    /// ----- SEARCHING USER CONTACT
    /// =====================================================
    public UsersResponseDTOs.SearchedContact getUser(UUID userId) {
        UsersResponseDTOs.UserDTO u = users.findById(userId).map(this::toUserDTO).orElseThrow(() -> new ResourceNotFoundException("Recipient resolution failed."));
        return new UsersResponseDTOs.SearchedContact(u, null);
    }

    /// =====================================================
    /// ----- SEARCHING CONTACT ASSOCIATED WITH EXTERNAL PROVIDERS(BANK, MOBILE MONEY)
    /// =====================================================
    public UsersResponseDTOs.SearchedContact getExternalRecipient(
            String institutionName,
            String institutionCode
    ) {
        BanksModel b = banks.getBankByNameIgnoreCaseAndCode(institutionName, institutionCode);
        if (b != null) {
            return new UsersResponseDTOs.SearchedContact(null, toProvider(b));
        } else {
            MobileMoneyProvidersModel m = momos.getProviderByNameIgnoreCaseAndCode(institutionName, institutionCode);
            return new UsersResponseDTOs.SearchedContact(null, toProvider(m));
        }
    }

    /// ==============================================
    /// ------------ OVERLOAD ToPROVIDER MAPPER
    /// ==============================================
    private UsersResponseDTOs.Provider toProvider(BanksModel b) {
        return new UsersResponseDTOs.Provider(
                b.getName(),
                b.getCode(),
                b.getCountryCode(),
                null,
                "BANK"
        );
    }

    private UsersResponseDTOs.Provider toProvider(MobileMoneyProvidersModel b) {
        return new UsersResponseDTOs.Provider(
                b.getName(),
                b.getCode(),
                b.getCountryCode(),
                b.getLogoUrl(),
                "MOBILE_MONEY"
        );
    }

    /// ============================================================
    /// ------ GETTING TRANSACITON BY ID
    /// ============================================================
    private TransactionModel transactionFor(UUID txnId) {
        return transactions.findById(txnId).orElseThrow(() -> new ResourceNotFoundException("Transaction not found."));
    }

    /// ====================================================
    /// ----------- VALIDATE AND VERIFY USER ACCOUNT ACTIVENESS
    /// ====================================================
    private void verifyUser(UUID userId) {
        if (notActive(userFor(userId).getStatus())) {
            throw new ResolutionException("Your account is currently not active! contact support and resolve this issue.");
        }
    }
}
