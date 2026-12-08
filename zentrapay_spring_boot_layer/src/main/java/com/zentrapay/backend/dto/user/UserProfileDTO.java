package com.zentrapay.backend.dto.user;

import com.zentrapay.backend.services.common.Datatypes;

import java.time.LocalDate;
import java.time.LocalDateTime;

// The profile and identity details of the signed-in user, with where their verification stands
public record UserProfileDTO(
        LocalDate dateOfBirth,
        String countryCode,
        String addressLine1,
        String addressLine2,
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
