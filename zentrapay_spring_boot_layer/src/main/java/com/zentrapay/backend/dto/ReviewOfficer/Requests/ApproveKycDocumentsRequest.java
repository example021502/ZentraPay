package com.zentrapay.backend.dto.ReviewOfficer.Requests;

// The officer approves what is on record; only an optional note comes with the decision
public record ApproveKycDocumentsRequest(
        String note
) {
}
