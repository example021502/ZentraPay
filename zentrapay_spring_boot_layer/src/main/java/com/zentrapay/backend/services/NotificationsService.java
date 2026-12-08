package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.notifications.NotificationDTO;
import com.zentrapay.backend.entity.NotificationModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.NotificationRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class NotificationsService {

    private final NotificationRepository notificationRepository;

    @Transactional(readOnly = true)
    public List<NotificationDTO> list(UUID userId, int limit, int offset) {
        int wanted = Math.max(offset, 0) + Math.max(limit, 1);
        return notificationRepository.findByUserIdOrderByCreatedAtDesc(userId, PageRequest.of(0, wanted)).stream()
                .skip(Math.max(offset, 0))
                .limit(Math.max(limit, 1))
                .map(NotificationsService::toDTO)
                .toList();
    }

    @Transactional
    public NotificationDTO markRead(UUID userId, UUID notificationId) {
        NotificationModel notification = notificationRepository.findById(notificationId)
                .filter(n -> n.getUserId().equals(userId))
                .orElseThrow(() -> new ResourceNotFoundException("Notification not found"));
        if (!Boolean.TRUE.equals(notification.getIsRead())) {
            notification.setIsRead(true);
            notification = notificationRepository.save(notification);
        }
        return toDTO(notification);
    }

    @Transactional
    public void newNote(
            UUID userId,
            String title,
            String message,
            Datatypes.NotificationTypes type,
            String referenceId) {
        if (userId == null) {
            return;
        }
        NotificationModel n = new NotificationModel();
        n.setUserId(userId);
        n.setTitle(truncate(title, 120));
        n.setMessage(truncate(message, 1000));
        n.setType(type.getType());
        n.setReferenceId(truncate(referenceId, 100));
        notificationRepository.save(n);
    }

    private static String truncate(String text, int max) {
        return text == null || text.length() <= max ? text : text.substring(0, max);
    }

    private static NotificationDTO toDTO(NotificationModel n) {
        return new NotificationDTO(n.getId(), n.getTitle(), n.getMessage(), n.getType(), n.getReferenceId(),
                Boolean.TRUE.equals(n.getIsRead()), n.getCreatedAt());
    }
}
