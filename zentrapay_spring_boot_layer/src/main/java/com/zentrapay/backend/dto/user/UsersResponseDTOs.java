package com.zentrapay.backend.dto.user;

import com.zentrapay.backend.entity.UserBankModel;
import com.zentrapay.backend.services.common.Datatypes;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public class UsersResponseDTOs {
    /// / ==================================================
    /// -------------- USER AUTHENTICATION RESPONSE...
    /// / ==================================================
    public record usersAuthResponse(
            String token,
            UUID userId,
            String email,
            String firstName,
            String lastName
    ) {
    }

    /// / ==================================================
    /// -------------- USER QR CODE INFORMATION RESPONSE...
    /// / ==================================================
    public record UserQRInfo(
            UUID userId,
            String email,
            String firstName,
            String lastName,
            String phoneNumber,
            String countryCode,
            String zentag,
            Datatypes.UserType userType
    ) {
    }

    /// / ==================================================
    /// -------------- USER PROFILE INFORMATION RESPONSE...
    /// / ==================================================
    public record UserProfileDTO(
            LocalDate dateOfBirth,
            String countryCode,
            String address1,
            String address2,
            String cityName,
            String stateOrRegion,
            String postalCode,
            String occupationTitle,
            Datatypes.AntiMoneyStatuses antiMoneyLaunderingStatus,
            boolean isPoliticallyExposedPerson,
            Datatypes.UserRiskScoreLevel riskScoreLevel,
            LocalDateTime createdAt,
            LocalDateTime updatedAt
    ) {
    }

    /// / ==================================================
    /// -------------- ALL USER INFORMATION RESPONSE...
    /// / ==================================================
    public record UserInformationResponseDTO(
            UserDTO user,
            UserProfileDTO profile,
            List<KYCDocumentsDTO> documents
    ) {
    }

    /// / ==================================================
    /// -------------- USER INFORMATION...
    /// / ==================================================
    public record UserDTO(
            UUID userId,
            String firstName,
            String lastName,
            String email,
            String phoneNumber,
            String countryCode,
            LocalDateTime createdAt,
            Datatypes.UserStatus status,
            Datatypes.UserType userType,
            short kycTier
    ) {
    }

    /// / ==================================================
    /// -------------- USER RECEIVER INFORMATION...
    /// / ==================================================
    public record ReceiveInfoDTO(
            String userId,
            String fullName,
            String zentag,
            String qrPayload,
            List<UserBankModel> linkedAccounts
    ) {
    }

    /// / ==================================================
    /// -------------- USER PIN VERIFICATION RESPONSE...
    /// / ==================================================
    public record PinVerifyResponseDTO(
            boolean valid
    ) {
    }

    /// / ==================================================
    /// -------------- MERCHANT ACCOUNT INFORMATION RESPONSE...
    /// / ==================================================
    public record MerchantProfileDTO(
            String businessName,
            String businessRegistrationNumber,
            String taxIdentificationNumber,
            String businessCategoryCode,
            String businessCountryCode,
            String businessAddress
    ) {
    }

    /// / ==================================================
    /// -------------- USER KYC DOCUMENT INFORMATION RESPONSE...
    /// / ==================================================
    public record KYCDocumentsDTO(
            UUID id,
            UUID verificationId,
            Datatypes.KYCDocumentType type,
            String documentNumber,
            String documentIssuingCountry,
            Integer expirationMonth,
            Integer expirationYear,
            Datatypes.KYCDocumentVerificationStatus status,
            String frontImageUrl,
            String backImageUrl,
            String selfieImageUrl,
            String rejectionReason,
            LocalDateTime reviewedAt,
            UUID reviewedBy,
            String reviewNote,
            Long version,
            LocalDateTime submittedAt,
            LocalDateTime updatedAt
    ) {
    }

    /// =================================================
    /// ----------- SEARCHED CONTACTS
    /// =================================================
    public record SearchedContacts(
            List<UserDTO> appUsers,
            List<Provider> providers
    ) {
    }

    /// =================================================
    /// ----------- SEARCHED CONTACTS
    /// =================================================
    public record SearchedContact(
            UserDTO appUser,
            Provider provider
    ) {
    }

    /// =================================================
    /// ----------- SEARCHED CONTACTS
    /// =================================================
    public record Provider(
            String code,
            String name,
            String countryCode,
            String logo,
            String type
    ) {
    }


}