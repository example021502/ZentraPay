package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.InvestmentModel;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface InvestmentRepository extends JpaRepository<InvestmentModel, UUID> {

    List<InvestmentModel> findByUserIdOrderByCreatedAtDesc(UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT i FROM InvestmentModel i WHERE i.id = :id AND i.userId = :userId")
    Optional<InvestmentModel> findOwnedForUpdate(@Param("id") UUID id, @Param("userId") UUID userId);
}
