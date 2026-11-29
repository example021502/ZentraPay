package com.zentrapay.backend.service.transaction;

import com.zentrapay.backend.dto.transaction.TransactionDTO;
import com.zentrapay.backend.dto.transaction.TransactionPageDTO;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.service.common.IdempotencyKeys;
import com.zentrapay.backend.service.common.Utils;
import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class TransactionsServices {

    private final TransactionRepository transactionRepository;
    private final EntityManager entityManager;

    @Transactional(readOnly = true)
    public TransactionPageDTO getHistory(UUID userId, int page, int size) {
        int safeSize = size > 0 ? Math.min(size, 100) : 20;
        int safePage = Math.max(page, 0);
        Page<TransactionModel> result = transactionRepository.findUserHistory(
                userId, PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.DESC, "createdAt")));
        return new TransactionPageDTO(
                result.getContent().stream().map(txn -> toDto(txn, userId)).toList(),
                result.getNumber(),
                result.getSize(),
                result.getTotalElements(),
                result.getTotalPages());
    }

    // The transaction as seen by one of its two sides
    public TransactionDTO toDto(TransactionModel t, UUID userId) {
        boolean credit = Utils.isCredit(t.getReceiverId(), userId);
        BigDecimal fee = t.getFeeAmount() == null ? BigDecimal.ZERO : t.getFeeAmount();
        // The sender's side shows everything that left the account, fee included
        BigDecimal debited = t.getAmount() == null ? null : t.getAmount().add(fee);
        boolean showSender = credit && t.getSenderName() != null;
        return new TransactionDTO(
                t.getId(),
                t.getReceiverId(),
                t.getInternalReferenceId(),
                t.getDestinationIdentifier(),
                Utils.getSignedAmount(t.getReceiverId(), userId, t.getSourceCurrencyCode(),
                        t.getDestinationCurrencyCode(), t.getDestinationAmount(), debited),
                t.getStatus(),
                showSender ? t.getSenderName() : t.getReceiverName(),
                showSender ? t.getSenderPhoneNumber() : t.getReceiverPhoneNumber(),
                t.getCreatedAt(),
                t.getTransactionType(),
                t.getFailureReason(),
                t.getPurpose());
    }

    @Transactional
    public TransactionModel save(TransactionModel t) {
        return transactionRepository.save(t);
    }

    public TransactionModel getTransaction(UUID transactionId) {
        return transactionRepository.findById(transactionId)
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
    }

    // The earlier attempt made with this client key, if any
    public Optional<TransactionModel> findByIdempotencyKey(UUID userId, String clientKey) {
        return transactionRepository.findByIdempotencyKey(IdempotencyKeys.scoped(userId, clientKey));
    }

    // Locks the transaction row until the surrounding transaction ends and re-reads its current state
    @Transactional(propagation = Propagation.MANDATORY)
    public TransactionModel getAndLockTransaction(UUID transactionId) {
        TransactionModel txn = transactionRepository.findByIdForUpdate(transactionId)
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
        entityManager.refresh(txn);
        return txn;
    }
}
