package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.ProfilesModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface ProfilesRepository extends JpaRepository<ProfilesModel, UUID> {

    Optional<ProfilesModel> getProfileByUserId(UUID userId);

}
