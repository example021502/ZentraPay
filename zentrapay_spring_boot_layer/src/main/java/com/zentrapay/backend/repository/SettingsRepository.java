package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.SettingsModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface SettingsRepository extends JpaRepository<SettingsModel, UUID> {
    Optional<SettingsModel> getSettingsByUserId(UUID userId);
}
