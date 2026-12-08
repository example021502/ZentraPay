package com.zentrapay.backend.dto.user;

import com.zentrapay.backend.services.common.Datatypes;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

// The profile and identity details of the signed-in user, with where their verification stands
public record KYCDocumentsDTO(
        UUID id,
        UUID verificationId,
        Datatypes.KYCDocumentType type,
        String documentNumber,
        String documentIssuingCountry,
        LocalDate expirationDate,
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
