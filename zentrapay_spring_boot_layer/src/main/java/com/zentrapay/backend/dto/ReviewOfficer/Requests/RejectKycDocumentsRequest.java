package com.zentrapay.backend.dto.ReviewOfficer.Requests;

// The reason is shown to the user, so they know what to fix
public record RejectKycDocumentsRequest(
        String note
) {
}
