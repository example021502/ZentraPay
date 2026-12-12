package com.zentrapay.backend.services.profile;

import com.zentrapay.backend.entity.ProfilesModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.ProfilesRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class ProfileServices {

    private final ProfilesRepository profiles;

    /// --- INITIALIZING NEW USER PROFILE
    @Transactional
    public void initializeProfile(UUID userId, String country) {
        ProfilesModel p = new ProfilesModel();
        p.setUserId(userId);
        p.setCountryCode(country);
        profiles.save(p);
    }

    @Transactional
    public ProfilesModel profileFor(UUID userId) {
        return profiles.getProfileByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Profile not found."));
    }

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
        ProfilesModel p = profileFor(userId);
        if (dateOfBirth != null && !p.getDateOfBirth().equals(dateOfBirth)) {
            p.setDateOfBirth(dateOfBirth);
        }
        if (address1 != null && !p.getAddress1().equalsIgnoreCase(address1.trim())) {
            p.setAddress1(address1);
        }
        if (address2 != null && !p.getAddress2().equalsIgnoreCase(address2.trim())) {
            p.setAddress1(address2);
        }
        if (cityName != null && !p.getCityName().equalsIgnoreCase(cityName.trim())) {
            p.setCityName(cityName);
        }
        if (stateOrRegion != null && !p.getStateOrRegion().equalsIgnoreCase(stateOrRegion.trim())) {
            p.setStateOrRegion(stateOrRegion);
        }
        if (postalCode != null && !p.getPostalCode().trim().equalsIgnoreCase(postalCode.trim())) {
            p.setPostalCode(postalCode);
        }
        if (occupationTitle != null && !occupationTitle.trim().equalsIgnoreCase(p.getOccupationTitle().trim())) {
            p.setOccupationTitle(occupationTitle);
        }
    }

}
