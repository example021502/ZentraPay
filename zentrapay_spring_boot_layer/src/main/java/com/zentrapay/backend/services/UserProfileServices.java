package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.user.UserProfileDTO;
import com.zentrapay.backend.entity.UserProfileModel;
import com.zentrapay.backend.repository.UserProfileRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.util.UUID;

// The personal details kept next to the account
@Service
@RequiredArgsConstructor
public class UserProfileServices {

    private final UserProfileRepository profiles;
    private final Clock clock;

    @Transactional
    public void initializeProfile(UUID userId, String countryCode) {
        profiles.findById(userId).orElseGet(() -> {
            UserProfileModel profile = new UserProfileModel();
            profile.setUserId(userId);
            profile.setCountryCode(countryCode);
            return profiles.save(profile);
        });
    }

    @Transactional(readOnly = true)
    public UserProfileModel getProfile(UUID userId) {
        return profiles.getProfileByUserId(userId).orElseGet(() -> null);
    }

    public UserProfileDTO MapProfileToDTO(UserProfileModel p) {
        if (p == null) {
            return null;
        }
        return new UserProfileDTO(
                p.getDateOfBirth(),
                p.getCountryCode(),
                p.getAddressLine1(),
                p.getAddressLine2(),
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

    // Applies the fields that were sent. True when the request carried any profile field
    @Transactional
    public void updateProfile(
            UUID userId,
            LocalDate dateOfBirth,
            String address1,
            String address2,
            String cityName,
            String stateOrRegion,
            String postalCode,
            String occupationTitle
    ) {
        if (dateOfBirth != null && !dateOfBirth.isBefore(LocalDate.now(clock))) {
            throw new IllegalArgumentException("Please enter a valid date of birth");
        }
        UserProfileModel p = getProfile(userId);

        if (dateOfBirth != null) {
            p.setDateOfBirth(dateOfBirth);
        }

        if (!address1.isBlank()) {
            p.setAddressLine1(address1);
        }
        if (!address2.isBlank()) {
            p.setAddressLine1(address2);
        }
        if (!cityName.isBlank()) {
            p.setCityName(cityName);
        }
        if (!stateOrRegion.isBlank()) {
            p.setStateOrRegion(stateOrRegion);
        }
        if (!postalCode.isBlank()) {
            p.setPostalCode(postalCode);
        }
        if (!occupationTitle.isBlank()) {
            p.setOccupationTitle(occupationTitle);
        }

    }

    private static boolean given(String value) {
        return value != null && !value.isBlank();
    }
}
