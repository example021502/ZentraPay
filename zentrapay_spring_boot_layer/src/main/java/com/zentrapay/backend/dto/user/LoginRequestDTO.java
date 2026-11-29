package com.zentrapay.backend.dto.user;

import jakarta.validation.constraints.NotBlank;

// Sign in with an email address or a phone number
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
