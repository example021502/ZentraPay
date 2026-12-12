package com.zentrapay.backend.services.wallet;

import com.zentrapay.backend.dto.accounts.WalletResponseDTOs;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.TransactionsRepository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class TransactionsServices {
    private final TransactionsRepository transactions;

    /// TRANSACTIONS HISTORY...
    @Transactional(readOnly = true)
    public WalletResponseDTOs.History getHistory(UUID userId, Pageable page) {
        List<WalletResponseDTOs.Transaction> history = transactions.getTransactionBySenderIdOrReceiverId(userId, userId, page).stream()
                .map(t -> toDTO(t, userId)).toList();
        return new WalletResponseDTOs.History(history);
    }

    /// ==============================
    /// ----- GET A TRANSACTION BY IDEMPOTENCY...
    /// ==============================
    public Optional<TransactionModel> transactionFor(String idempotencyKey) {
        return transactions.getTransactionByIdempotencyKey(idempotencyKey);
    }

    /// ==========================================================
    /// ------- SAVING A NEW TRANSACTION DRAFT
    /// ==========================================================
    public TransactionModel newDraft(
            String externalReference,
            String transferCode,
            Datatypes.TransactionScope scope,
            String idempotencyKey,
            BigDecimal sourceAmount,
            BigDecimal destinationAmount,
            String sourceCurrencyCode,
            String destinationCurrencyCode,
            BigDecimal feeAmount,
            BigDecimal exchangeRate,
            UUID rateId,
            Datatypes.TransactionStatus status,
            Datatypes.TransactionType transactionType,
            Datatypes.PaymentMethod method,
            Datatypes.Gateway gateway,
            UUID senderId,
            String senderName,
            String senderEmail,
            String senderPhonerNumber,
            UUID receiverId,
            String receiverName,
            String receiverEmail,
            String receiverPhoneNumber,
            String sourceIdentifier,
            String destinationIdentifier,
            String institutionName,
            String institutionCode,
            String purpose,
            String failureReason,
            Map<String, Object> metadata
    ) {
        TransactionModel t = new TransactionModel();
        t.setEntryId(Utils.getEntryId());
        t.setInternalReferenceId(Utils.getRandomId(Utils.getInternalReferencePrefix));
        t.setExternalReferenceId(externalReference);
        t.setTransferCode(transferCode);
        t.setScope(scope);
        t.setIdempotencyKey(idempotencyKey);
        t.setSourceAmount(sourceAmount);
        t.setDestinationAmount(destinationAmount);
        t.setSourceCurrencyCode(sourceCurrencyCode);
        t.setDestinationCurrencyCode(destinationCurrencyCode);
        t.setFeeAmount(feeAmount);
        t.setExchangeRate(exchangeRate);
        t.setRateId(rateId);
        t.setStatus(status);
        t.setTransactionType(transactionType);
        t.setMethod(method);
        t.setGateway(gateway);
        t.setSenderId(senderId);
        t.setSenderName(senderName);
        t.setSenderEmail(senderEmail);
        t.setSenderPhoneNumber(senderPhonerNumber);
        t.setReceiverId(receiverId);
        t.setReceiverName(receiverName);
        t.setReceiverEmail(receiverEmail);
        t.setReceiverPhoneNumber(receiverPhoneNumber);
        t.setSourceIdentifier(sourceIdentifier);
        t.setDestinationIdentifier(destinationIdentifier);
        t.setInstitutionName(institutionName);
        t.setInstitutionCode(institutionCode);
        t.setPurpose(purpose);
        t.setFailureReason(failureReason);
        t.setMetadata(metadata);
        t.setVersion(t.getVersion() + 1L);
        return transactions.save(t);
    }

    private WalletResponseDTOs.Transaction toDTO(TransactionModel t, UUID userId) {
        return new WalletResponseDTOs.Transaction(
                t.getId(),
                Utils.getDirection(userId, t.getSenderId()),
                t.getInternalReferenceId(),
                t.getScope(),
                t.getIdempotencyKey(),
                Utils.getSignedAmount(t.getSenderId(), userId, t.getSourceCurrencyCode(), t.getDestinationCurrencyCode(), t.getSourceAmount(), t.getDestinationAmount()),
                t.getStatus(),
                t.getTransactionType(),
                t.getMethod(),
                t.getGateway(),
                t.getSenderName(), t.getReceiverName(),
                t.getPurpose(),
                t.getFailureReason(),
                t.getMetadata(),
                t.getCreatedAt(),
                t.getUpdatedAt()
        );
    }
}
