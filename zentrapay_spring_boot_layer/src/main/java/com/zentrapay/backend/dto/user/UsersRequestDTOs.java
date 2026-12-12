package com.zentrapay.backend.dto.user;

import com.fasterxml.jackson.annotation.JsonAlias;
import com.zentrapay.backend.services.common.Datatypes;
import jakarta.validation.constraints.*;

import java.time.LocalDate;

public class UsersRequestDTOs {
    /// =============================================================
    /// --------------- USER REGISTER REQUEST
    /// =============================================================
    public record RegisterRequestDTO(
            @AssertTrue(message = "Please read, understand and accept our terms or privacy policy to continue") Boolean termsConsent,
            @NotBlank(message = "First name is required") String firstName,
            @NotBlank(message = "Last name is required") String lastName,
            @NotBlank(message = "Email is required") @Email(message = "Invalid email format") String email,
            @NotBlank(message = "Phone number is required") String phoneNumber,
            @NotBlank(message = "Country code is required") String countryCode,
            // Same rules as change / reset password (CredentialService), so a user is never
            // allowed to register with a password they could not later set
            @NotBlank(message = "Password is required")
            @Size(min = 8, max = 32, message = "Your password must be 8 to 32 characters long")
            String password,
            @NotBlank(message = "PIN is required")
            @Pattern(regexp = "\\d{4}", message = "Your PIN must be exactly 4 digits")
            String pin
    ) {
        /**
         * Never print the password or PIN: a record's default toString would put both in the logs.
         */
        @Override
        public String toString() {
            return "RegisterRequestDTO[email=" + email + ", phoneNumber=" + phoneNumber + ", countryCode=" + countryCode + "]";
        }
    }

    /// =============================================================
    /// --------------- USER PIN VERIFICATION REQUEST
    /// =============================================================
    public record PinVerifyRequestDTO(
            @NotBlank(message = "PIN is required") String pin
    ) {
    }

    /// =============================================================
    /// --------------- USER LOGIN REQUEST
    /// =============================================================
    public record LoginRequestDTO(
            String email,
            String phoneNumber,
            @NotBlank(message = "Password is required") String password
    ) {
        public LoginRequestDTO {
            email = email == null ? "" : email.trim();
            phoneNumber = phoneNumber == null ? "" : phoneNumber.trim();
        }

        // Never print the password
        @Override
        public String toString() {
            return "LoginRequestDTO[email=" + email + ", phoneNumber=" + phoneNumber + "]";
        }
    }

    /// =============================================================
    /// --------------- USER CHANGE PASSWORD REQUEST
    /// =============================================================
    public record ChangePasswordRequestDTO(
            @NotBlank(message = "Your current password is required") String currentPassword,
            @NotBlank(message = "A new password is required") String newPassword
    ) {
    }

    /// =============================================================
    /// --------------- USER CHANGE PIN REQUEST
    /// =============================================================
    public record ChangePinRequestDTO(
            @NotBlank(message = "Your current PIN is required") String currentPin,
            @NotBlank(message = "A new PIN is required") String newPin
    ) {
    }

    /// =============================================================
    /// --------------- USER VERIFY RESET CODE REQUEST
    /// =============================================================
    /**
     * The code that was emailed to the user.
     */
    public record VerifyResetCodeRequestDTO(
            @NotBlank(message = "Paste the code from your email") String code
    ) {
    }

    /// =============================================================
    /// --------------- USER RESET PASSWORD REQUEST
    /// =============================================================
    public record ResetPasswordRequestDTO(
            @NotBlank(message = "Reset token is required") String resetToken,
            @NotBlank(message = "A new password is required") String newPassword
    ) {
    }

    /// =============================================================
    /// --------------- USER RESET PIN REQUEST
    /// =============================================================
    public record ResetPinRequestDTO(
            @NotBlank(message = "Reset token is required") String resetToken,
            @NotBlank(message = "A new PIN is required") String newPin
    ) {
    }

    /**
     * Answer to "forgot": where the email went and how long the code lives.
     */
    public record ResetRequestedDTO(String emailHint, int expiresInMinutes) {
    }

    /**
     * Answer to a correct code: the short-lived token that opens the "new password / PIN" step.
     */
    public record ResetTokenDTO(String resetToken, int expiresInMinutes) {
    }

    /// =============================================================
    /// --------------- USER PROFILE UPDATE REQUEST
    /// =============================================================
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
            Integer documentExpirationMonth,
            Integer documentExpirationYear,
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
        // Comment: Resolves raw document type strings into Datatypes.KYCDocumentType using normalized matching
        public Datatypes.KYCDocumentType resolveDocumentType() {
            if (documentType == null || documentType.isBlank()) {
                throw new IllegalArgumentException("Document type is required");
            }

            // Comment: Normalize input so values like "PASSPORT", "passport", or "national-id" match reliably
            String normalized = documentType.trim().toLowerCase().replace('-', '_').replace(' ', '_');

            return switch (normalized) {
                case "passport" -> Datatypes.KYCDocumentType.PASSPORT;
                case "national_id", "nationalid", "id_card" -> Datatypes.KYCDocumentType.NATIONAL_ID;
                case "driver_licence", "drivers_licence", "driver_license", "drivers_license", "driving_licence",
                     "driving_license" -> Datatypes.KYCDocumentType.DRIVER_LICENCE;
                default -> throw new IllegalArgumentException("Unsupported KYC document type: " + documentType);
            };
        }
    }

}
