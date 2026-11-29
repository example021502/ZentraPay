package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.DocumentModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface LegalDocumentsRepository extends JpaRepository<DocumentModel, UUID> {
}
