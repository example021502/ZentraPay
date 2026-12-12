package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.TransactionModel;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface TransactionsRepository extends JpaRepository<TransactionModel, UUID> {
    List<TransactionModel> getTransactionBySenderIdOrReceiverId(UUID senderId, UUID receiverId, Pageable pageable);

    Optional<TransactionModel> getTransactionByIdempotencyKey(String idempotencyKey);
}
