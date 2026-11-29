package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.FxQuoteModel;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface FxQuoteRepository extends JpaRepository<FxQuoteModel, UUID> {

    // Locked so that one quote can never pay for two transfers
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT q FROM FxQuoteModel q WHERE q.id = :id AND q.userId = :userId")
    Optional<FxQuoteModel> findOwnedForUpdate(@Param("id") UUID id, @Param("userId") UUID userId);
}
