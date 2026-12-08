package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.FxRatesModel;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface FxRatesRepository extends JpaRepository<FxRatesModel, UUID> {

    // Locked so that one quote can never pay for two transfers
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT q FROM FxRatesModel q WHERE q.id = :id AND q.userId = :userId")
    Optional<FxRatesModel> findTopByBaseIgnoreCaseAndQuoteIgnoreCaseOrderByCreatedAtDesc(@Param("base") String base, @Param("quote") String quote);
}
