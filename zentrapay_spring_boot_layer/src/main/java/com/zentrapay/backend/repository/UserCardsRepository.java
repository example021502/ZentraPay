package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.UserCardModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UserCardsRepository extends JpaRepository<UserCardModel, UUID> {

    List<UserCardModel> findByUserId(UUID userId);

    List<UserCardModel> findByUserIdAndStatusOrderByIsDefaultDescIssuedAtDesc(UUID userId, Datatypes.CardStatus status);

    Optional<UserCardModel> findByIdAndUserId(UUID id, UUID userId);

    Optional<UserCardModel> findByUserIdAndProviderAndSignature(UUID userId, String provider, String signature);

    long countByUserIdAndStatus(UUID userId, Datatypes.CardStatus status);
}
