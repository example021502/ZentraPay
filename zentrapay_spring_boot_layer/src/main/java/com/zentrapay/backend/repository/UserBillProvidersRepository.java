package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.UserBillProviderModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UserBillProvidersRepository extends JpaRepository<UserBillProviderModel, UUID> {

    List<UserBillProviderModel> findByUserId(UUID userId);

    Optional<UserBillProviderModel> findFirstByUserIdAndProviderId(UUID userId, UUID providerId);
}
