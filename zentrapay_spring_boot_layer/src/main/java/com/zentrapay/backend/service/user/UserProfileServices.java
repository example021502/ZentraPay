package com.zentrapay.backend.service.user;

import com.zentrapay.backend.dto.user.requests.UserProfileUpdateRequest;
import com.zentrapay.backend.entity.UserProfileModel;
import com.zentrapay.backend.repository.UserProfileRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.Locale;
import java.util.Optional;
import java.util.UUID;

// The personal details kept next to the account
@Service
@RequiredArgsConstructor
public class UserProfileServices {

    private final UserProfileRepository profiles;

    @Transactional
    public UserProfileModel initializeProfile(UUID userId, String countryCode) {
        return profiles.findById(userId).orElseGet(() -> {
            UserProfileModel profile = new UserProfileModel();
            profile.setUserId(userId);
            profile.setCountryCode(countryCode);
            return profiles.save(profile);
        });
    }

    @Transactional(readOnly = true)
    public Optional<UserProfileModel> findProfile(UUID userId) {
        return profiles.findById(userId);
    }

    // Applies the fields that were sent. True when the request carried any profile field
    @Transactional
    public boolean populateUserProfile(UUID userId, UserProfileUpdateRequest req) {
        boolean any = req.dateOfBirth() != null || given(req.nationalityCountryCode()) || given(req.addressLine1())
                || req.addressLine2() != null || given(req.cityName()) || given(req.stateOrRegion())
                || given(req.postalCode()) || given(req.occupationTitle());
        if (!any) {
            return false;
        }
        if (req.dateOfBirth() != null && !req.dateOfBirth().isBefore(LocalDate.now())) {
            throw new IllegalArgumentException("Please enter a valid date of birth");
        }
        UserProfileModel p = profiles.findById(userId).orElseGet(() -> {
            UserProfileModel created = new UserProfileModel();
            created.setUserId(userId);
            return created;
        });
        if (req.dateOfBirth() != null) {
            p.setDateOfBirth(req.dateOfBirth());
        }
        if (given(req.nationalityCountryCode())) {
            p.setCountryCode(req.nationalityCountryCode().trim().toUpperCase(Locale.ROOT));
        }
        if (given(req.addressLine1())) {
            p.setAddressLine1(req.addressLine1().trim());
        }
        // The second address line may be cleared
        if (req.addressLine2() != null) {
            p.setAddressLine2(req.addressLine2().trim());
        }
        if (given(req.cityName())) {
            p.setCityName(req.cityName().trim());
        }
        if (given(req.stateOrRegion())) {
            p.setStateOrRegion(req.stateOrRegion().trim());
        }
        if (given(req.postalCode())) {
            p.setPostalCode(req.postalCode().trim());
        }
        if (given(req.occupationTitle())) {
            p.setOccupationTitle(req.occupationTitle().trim());
        }
        profiles.save(p);
        return true;
    }

    private static boolean given(String value) {
        return value != null && !value.isBlank();
    }
}
