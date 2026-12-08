package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.UserProfileModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface UserProfileRepository extends JpaRepository<UserProfileModel, UUID> {
    Optional<UserProfileModel> getProfileByUserId(UUID userId);
}
