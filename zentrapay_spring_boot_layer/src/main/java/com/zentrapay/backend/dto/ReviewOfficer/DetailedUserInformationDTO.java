package com.zentrapay.backend.dto.ReviewOfficer;

import com.zentrapay.backend.dto.user.UserDTO;
import com.zentrapay.backend.entity.KYCDocumentModel;
import com.zentrapay.backend.entity.UserProfileModel;

// What a verification officer sees. The account is a DTO so password and PIN hashes never leave the server
public record DetailedUserInformationDTO(
        UserDTO user,
        UserProfileModel profile,
        KYCDocumentModel document
) {
}
