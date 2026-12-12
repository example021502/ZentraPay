package com.zentrapay.backend.services.notifications;

import com.zentrapay.backend.entity.KYCDocumentModel;
import com.zentrapay.backend.entity.NotificationModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.KYCDocumentsRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationsServices {

    @Transactional
    public void newNote(
            UUID userId,
            String title,
            String message,
            Datatypes.NotificationTypes type,
            String referenceId
    ) {
        NotificationModel n = new NotificationModel();
        n.setUserId(userId);
        n.setTitle(title);
        n.setMessage(message);
        n.setType(type);
        n.setReferenceId(referenceId);

    }
}