package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.services.common.Datatypes;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface TransactionRepository extends JpaRepository<TransactionModel, UUID> {

    // Ordering comes from the Pageable
    @Query("SELECT t FROM TransactionModel t WHERE t.senderId = :userId OR t.receiverId = :userId")
    Page<TransactionModel> findUserHistory(@Param("userId") UUID userId, Pageable pageable);

    @Query("SELECT t FROM TransactionModel t WHERE (t.senderId = :userId OR t.receiverId = :userId) "
            + "AND t.createdAt >= :from AND t.status IN :statuses")
    List<TransactionModel> findUserSince(@Param("userId") UUID userId, @Param("from") LocalDateTime from,
                                         @Param("statuses") Collection<Datatypes.TransactionStatus> statuses);

    @Query("SELECT t FROM TransactionModel t WHERE (t.senderId = :userId OR t.receiverId = :userId) "
            + "AND t.transactionType IN :types ORDER BY t.createdAt DESC")
    List<TransactionModel> findUserByTypes(@Param("userId") UUID userId,
                                           @Param("types") Collection<Datatypes.TransactionType> types,
                                           Pageable pageable);

    Optional<TransactionModel> findByInternalReferenceId(String internalReferenceId);

    Optional<TransactionModel> findByExternalReferenceId(String externalReferenceId);

    // Open payments the reconciliation job should ask the gateway about
    @Query("SELECT t FROM TransactionModel t WHERE t.status IN :statuses AND t.updatedAt < :cutoff ORDER BY t.updatedAt")
    List<TransactionModel> findOpenBefore(@Param("statuses") Collection<Datatypes.TransactionStatus> statuses,
                                          @Param("cutoff") LocalDateTime cutoff, Pageable pageable);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT t FROM TransactionModel t WHERE t.id = :id")
    Optional<TransactionModel> findByIdForUpdate(@Param("id") UUID id);

    // Idempotency keys are stored per user (see IdempotencyKeys)
    Optional<TransactionModel> findBySenderIdAndIdempotencyKey(UUID senderId, String idempotencyKey);

    TransactionModel getTransactionBySenderIdAndIdempotencyKey(UUID senderId, String idempotencyKey);
}
