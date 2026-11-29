package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.SavingsGoalModel;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface SavingsGoalRepository extends JpaRepository<SavingsGoalModel, UUID> {

    List<SavingsGoalModel> findByUserIdOrderByCreatedAtDesc(UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT g FROM SavingsGoalModel g WHERE g.id = :goalId AND g.userId = :userId")
    Optional<SavingsGoalModel> findOwnedForUpdate(@Param("goalId") UUID goalId, @Param("userId") UUID userId);

    @Query("SELECT g.id FROM SavingsGoalModel g WHERE g.autoEnabled = true AND g.autoNextRun <= :now ORDER BY g.autoNextRun")
    List<UUID> findDueAutoSaveIds(@Param("now") LocalDateTime now, Pageable pageable);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT g FROM SavingsGoalModel g WHERE g.id = :goalId")
    Optional<SavingsGoalModel> findByIdForUpdate(@Param("goalId") UUID goalId);
}
