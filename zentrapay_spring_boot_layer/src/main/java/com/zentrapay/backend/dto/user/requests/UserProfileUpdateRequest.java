package com.zentrapay.backend.dto.user.requests;

import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

/**
 * Account, profile and identity details. Every field is optional: what is left out stays unchanged,
 * so a form can send one section at a time.
 */
public record UserProfileUpdateRequest(
        @Size(max = 60, message = "First name is too long")
        String firstName,
        @Size(max = 60, message = "Last name is too long")
        String lastName,
        @Email(message = "Invalid email format")
        @Size(max = 120, message = "Email is too long")
        String email,
        @Size(max = 20, message = "Phone number is too long")
        String phoneNumber,
        // Required with a new phone number: it must be the country the user registered in
        String countryCode,
        LocalDate dateOfBirth,
        @Size(max = 3, message = "Use the country code of your nationality")
        String nationalityCountryCode,
        // passport, national_id or driver_licence
        @JsonAlias("identityDocumentType")
        String documentType,
        @JsonAlias("identityDocumentNumber")
        @Size(max = 80, message = "ID document number is too long")
        String documentNumber,
        @JsonAlias("identityDocumentIssuingCountryCode")
        @Size(max = 3, message = "Use the code of the country that issued the ID")
        String documentIssuingCountryCode,
        @JsonAlias("identityDocumentExpirationDate")
        LocalDate documentExpirationDate,
        String frontImageUrl,
        String backImageUrl,
        String selfieImageUrl,
        @Size(max = 120, message = "Address is too long")
        String addressLine1,
        @Size(max = 120, message = "Address is too long")
        String addressLine2,
        @Size(max = 60, message = "City is too long")
        String cityName,
        @Size(max = 60, message = "State or region is too long")
        String stateOrRegion,
        @Size(max = 20, message = "Postal code is too long")
        String postalCode,
        @Size(max = 80, message = "Occupation is too long")
        String occupationTitle
) {
}
