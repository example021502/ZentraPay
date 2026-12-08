package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.KYCDocumentModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface KYCDocumentRepository extends JpaRepository<KYCDocumentModel, UUID> {

    // The user's current document set (the newest one)
    Optional<KYCDocumentModel> findFirstByUserIdOrderBySubmittedAtDesc(UUID userId);

    Optional<KYCDocumentModel> getDocumentByUserId(UUID userId);

    // Review queue, oldest first
    List<KYCDocumentModel> kycStatus(
            Datatypes.KYCDocumentVerificationStatus verificationStatus, Pageable pageable);
}
