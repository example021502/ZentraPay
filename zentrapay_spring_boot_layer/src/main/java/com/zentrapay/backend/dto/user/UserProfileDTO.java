package com.zentrapay.backend.dto.user;

import com.zentrapay.backend.service.common.Datatypes;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

// The profile and identity details of the signed-in user, with where their verification stands
public record UserProfileDTO(
        LocalDate dateOfBirth,
        String countryCode,
        String nationalityCountryCode,
        String identityDocumentType,
        String identityDocumentNumber,
        String identityDocumentIssuingCountryCode,
        LocalDate identityDocumentExpirationDate,
        String addressLine1,
        String addressLine2,
        String cityName,
        String stateOrRegion,
        String postalCode,
        String occupationTitle,
        Datatypes.AntiMoneyStatuses antiMoneyLaunderingStatus,
        boolean isPoliticallyExposedPerson,
        Datatypes.UserRiskScoreLevel riskScoreLevel,
        // pending, submitted, verified or rejected
        String KYCStatus,
        boolean hasIdDocumentFront,
        boolean hasIdDocumentBack,
        boolean hasSelfie,
        // Empty once everything needed for a review has been provided
        List<String> missingRequirements,
        String kycReviewNote,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
