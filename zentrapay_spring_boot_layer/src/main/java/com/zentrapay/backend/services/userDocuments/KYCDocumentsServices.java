package com.zentrapay.backend.services.userDocuments;

import com.zentrapay.backend.entity.KYCDocumentModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.KYCDocumentsRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class KYCDocumentsServices {

    private final KYCDocumentsRepository documents;

    /// ==============================================
    /// GETTING USER KYC DOCUMENTS BY USER ID
    /// ==============================================
    @Transactional(readOnly = true)
    public KYCDocumentModel documentFor(UUID userId, Datatypes.KYCDocumentType type) {
        return documents.getDocumentByUserIdAndDocumentType(userId, type)
                .orElseThrow(() -> new ResourceNotFoundException("Document not found"));
    }

    /// ==============================================
    /// GETTING USER KYC DOCUMENTS BY USER ID
    /// ==============================================
    @Transactional(readOnly = true)
    public List<KYCDocumentModel> documentsFor(UUID userId) {
        return documents.getDocumentSByUserId(userId);
    }

    /// UPDATING USER KYC DOCUMENTS
    @Transactional
    public void updateDocuments(
            UUID userId,
            Datatypes.KYCDocumentType documentType,
            String documentNumber,
            Integer expirationMonth,
            Integer expirationYear,
            String issuingCountryCode,
            String frontImageUrl,
            String backImageUrl,
            String selfieImageUrl
    ) {
        KYCDocumentModel doc = documentFor(userId, documentType);
        KYCDocumentModel d = doc != null ? doc : new KYCDocumentModel();
        if (documentType != null && !documentType.equals(d.getDocumentType())) {
            d.setDocumentType(documentType);
        }
        if (notBlank(documentNumber) && !documentNumber.equals(d.getDocumentNumber())) {
            d.setDocumentNumber(documentNumber);
        }
        if (expirationMonth != null && !expirationMonth.equals(d.getDocumentExpirationMonth())) {
            d.setDocumentExpirationMonth(expirationMonth);
        }
        if (expirationYear != null && !expirationYear.equals(d.getDocumentExpirationYear())) {
            d.setDocumentExpirationYear(expirationYear);
        }
        if (notBlank(issuingCountryCode) && !issuingCountryCode.equalsIgnoreCase(d.getDocumentIssuingCountry())) {
            d.setDocumentIssuingCountry(issuingCountryCode);
        }
        if (notBlank(frontImageUrl) && !frontImageUrl.equalsIgnoreCase(d.getFrontImageUrl())) {
            d.setFrontImageUrl(frontImageUrl);
        }
        if (notBlank(backImageUrl) && !backImageUrl.equalsIgnoreCase(d.getBackImageUrl())) {
            d.setBackImageUrl(backImageUrl);
        }
        if (notBlank(selfieImageUrl) && !selfieImageUrl.equalsIgnoreCase(d.getSelfieImageUrl())) {
            d.setSelfieImageUrl(selfieImageUrl);
        }
        documents.save(d);
    }

    private boolean notBlank(String v) {
        return v.isBlank();
    }

    @Transactional
    public boolean checkSameDocument(UUID userId, Datatypes.KYCDocumentType type, String documentNumber) {
        return documents.existsByUserIdAndDocumentTypeAndDocumentNumber(userId, type, documentNumber);
    }
}