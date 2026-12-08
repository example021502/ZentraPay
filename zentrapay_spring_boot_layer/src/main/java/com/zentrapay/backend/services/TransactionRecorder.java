package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.UUID;

// Keeps a history row for an attempt that was refused before any money moved
@Slf4j
@Service
@RequiredArgsConstructor
public class TransactionRecorder {

    private final TransactionRepository transactionRepository;

    public void recordFailure(TransactionModel draft, String reason) {
        try {
            if (draft.getSourceCurrencyCode() == null || draft.getSourceCurrencyCode().length() != 3
                    || draft.getTransactionType() == null) {
                return;
            }
            draft.setId(null);
            draft.setVersion(null);
            draft.setInternalReferenceId("FAIL-" + UUID.randomUUID());
            // A refused attempt must not use up the client's idempotency key
            draft.setIdempotencyKey("failed:" + UUID.randomUUID());
            if (draft.getSourceAmount() == null || draft.getSourceAmount().signum() < 0) {
                draft.setSourceAmount(BigDecimal.ZERO);
            }
            if (draft.getFeeAmount() == null) {
                draft.setFeeAmount(BigDecimal.ZERO);
            }
            if (draft.getDestinationCurrencyCode() == null || draft.getDestinationCurrencyCode().length() != 3) {
                draft.setDestinationCurrencyCode(draft.getSourceCurrencyCode());
            }
            if (draft.getDestinationAmount() == null) {
                draft.setDestinationAmount(draft.getSourceAmount());
            }
            if (draft.getPurpose() == null || draft.getPurpose().isBlank()) {
                draft.setPurpose("Payment");
            }
            draft.setEntryId(Utils.getEntryId());
            draft.setStatus(Datatypes.TransactionStatus.FAILED);
            draft.setFailureReason(truncate(reason == null || reason.isBlank()
                    ? "The payment could not be completed" : reason));
            transactionRepository.saveAndFlush(draft);
        } catch (RuntimeException e) {
            // Never hide the original error behind a failure to write history
            log.warn("Could not record a failed attempt: {}", e.getMessage());
        }
    }

    private static String truncate(String text) {
        return text.length() > 250 ? text.substring(0, 250) : text;
    }
}
