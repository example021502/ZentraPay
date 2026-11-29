package com.zentrapay.backend.dto.notifications;

import java.time.LocalDateTime;
import java.util.UUID;

// type is the lower-case wire value of Datatypes.NotificationTypes, e.g. "debit"
public record NotificationDTO(
        UUID notificationId,
        String title,
        String message,
        String type,
        String referenceId,
        boolean isRead,
        LocalDateTime createdAt
) {
}
