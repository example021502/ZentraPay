package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.BillPaymentModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface BillPaymentRepository extends JpaRepository<BillPaymentModel, UUID> {

    List<BillPaymentModel> findTop50ByUserIdOrderByCreatedAtDesc(UUID userId);

    Optional<BillPaymentModel> findByTransactionId(UUID transactionId);
}
