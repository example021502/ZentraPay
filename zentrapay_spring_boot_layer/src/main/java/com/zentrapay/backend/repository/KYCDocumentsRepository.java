package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.KYCDocumentModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface KYCDocumentsRepository extends JpaRepository<KYCDocumentModel, UUID> {
    Optional<KYCDocumentModel> getDocumentByUserIdAndDocumentType(UUID userId, Datatypes.KYCDocumentType type);

    List<KYCDocumentModel> getDocumentSByUserId(UUID userId);

    boolean existsByUserIdAndDocumentTypeAndDocumentNumber(UUID userId, Datatypes.KYCDocumentType type, String documentNumber);
}
