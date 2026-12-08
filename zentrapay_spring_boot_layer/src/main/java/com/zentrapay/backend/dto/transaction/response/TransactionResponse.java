package com.zentrapay.backend.dto.transaction.response;

import com.zentrapay.backend.services.common.Datatypes;
import tools.jackson.databind.JsonNode;

import java.time.LocalDateTime;
import java.util.Map;
import java.util.UUID;

/**
 * Slim history row — exactly the fields the Flutter client's
 * {@code AppTransaction.fromJson} consumes, no more. Anything extra here
 * becomes an "Undefined" gap on the client when the shapes drift, so keep
 * this record locked to the frontend model:
 * transactionId, receiverId, TXN_Ref, destinationId, amount, status,
 * receiverName, receiverIdentifier, completedAt, transactionType.
 * <p>
 * {@code amount} is a pre-signed display string — "+GHS 100.00" for a credit
 * (the authenticated user is the receiver) or "-GHS 100.00" for a debit —
 * with the currency code folded in. The client keys its credit/debit colors,
 * icons and "Send Again" visibility off that leading sign.
 */
// Frontend-ready DTO combining core ledger fields with UI display/sorting metadata
public record TransactionResponse(
        UUID id,
        String internalReferenceId,
        Datatypes.TransactionDirection direction, // "INBOUND", "OUTBOUND", or "INTERNAL"
        Datatypes.TransactionScope scope,
        String idempotencyKey,
        String amount,
        Datatypes.TransactionStatus status,
        Datatypes.TransactionType type,
        Datatypes.PaymentMethod method,
        Datatypes.Gateway gateway,
        UUID senderId,
        String senderName,
        String senderEmail,
        String senderPhoneNumber,
        UUID receiverId,
        String receiverName,
        String receiverEmail,
        String receiverPhoneNumber,
        String destinationIdentifier,
        String purpose,
        String failureReason,
        Map<String, Object> metadata,
        LocalDateTime createdAt
) {
}
