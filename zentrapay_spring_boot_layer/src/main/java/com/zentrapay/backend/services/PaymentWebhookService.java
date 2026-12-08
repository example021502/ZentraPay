package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.services.card.CardVaultService;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import tools.jackson.databind.JsonNode;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

// Applies what the gateways tell us. Signatures are checked by the webhook controllers
@Slf4j
@Service
@RequiredArgsConstructor
public class PaymentWebhookService {

    private final LedgerOperations ledgerOperations;
    private final TransactionRepository transactionRepository;
    private final CardVaultService cardVaultService;
    private final TransactionsServicesReference transactionsServices;

    public void handlePaystackEvent(JsonNode payload) {
        String event = text(payload, "event");
        JsonNode data = payload.path("data");
        String reference = text(data, "reference");
        log.info("Paystack webhook: event={} reference={}", event, reference);
        Datatypes.Gateway gateway = Datatypes.Gateway.PAYSTACK;
        switch (event) {
            case "transfer.success" -> payoutSucceeded(reference, gateway);
            case "transfer.failed" -> payoutFailed(reference, gateway, false, "Paystack: transfer failed");
            case "transfer.reversed" -> payoutFailed(reference, gateway, true, "Paystack: transfer reversed");
            case "charge.success" -> checkoutPaid(reference,
                    data.path("amount").isNumber() ? data.path("amount").decimalValue().movePointLeft(2) : null,
                    text(data, "currency"));
            default -> log.info("Paystack webhook event {} ignored (no handler)", event);
        }
    }

    public void handleFlutterwaveEvent(JsonNode payload) {
        String event = text(payload, "event");
        JsonNode data = payload.path("data");
        String status = text(data, "status").toUpperCase();
        log.info("Flutterwave webhook: event={} status={}", event, status);
        Datatypes.Gateway gateway = Datatypes.Gateway.FLUTTERWAVE;
        if (event.startsWith("transfer")) {
            String reference = text(data, "reference");
            switch (status) {
                case "SUCCESSFUL", "SUCCESS" -> payoutSucceeded(reference, gateway);
                case "FAILED" -> payoutFailed(reference, gateway, false, "Flutterwave: transfer failed");
                case "REVERSED" -> payoutFailed(reference, gateway, true, "Flutterwave: transfer reversed");
                default -> log.info("Flutterwave transfer status {} is not final, ignoring", status);
            }
        } else if (event.startsWith("charge")) {
            String reference = text(data, "tx_ref");
            if ("SUCCESSFUL".equals(status) || "SUCCESS".equals(status)) {
                checkoutPaid(reference,
                        data.path("amount").isNumber() ? data.path("amount").decimalValue() : null,
                        text(data, "currency"));
            } else if ("FAILED".equals(status)) {
                checkoutFailed(reference, gateway, "Flutterwave: charge failed");
            }
        } else {
            log.info("Flutterwave webhook event {} ignored (no handler)", event);
        }
    }

    public void handleOnafriqEvent(JsonNode payload) {
        JsonNode data = payload.path("data");
        String reference = text(data, "reference");
        String status = text(data, "status").toUpperCase();
        log.info("Onafriq webhook: reference={} status={}", reference, status);
        Datatypes.Gateway gateway = Datatypes.Gateway.ONAFRIQ;
        switch (status) {
            case "SUCCESSFUL", "SUCCESS", "COMPLETED" -> payoutSucceeded(reference, gateway);
            case "FAILED", "REJECTED" -> payoutFailed(reference, gateway, false, "Onafriq: transfer failed");
            case "REVERSED" -> payoutFailed(reference, gateway, true, "Onafriq: transfer reversed");
            default -> log.info("Onafriq status {} is not final, ignoring", status);
        }
    }

    public void payoutSucceeded(String reference, Datatypes.Gateway gateway) {
        findPayout(reference, gateway).ifPresent(ledgerOperations::complete);
    }

    public void payoutFailed(String reference, Datatypes.Gateway gateway, boolean reversal, String reason) {
        findPayout(reference, gateway).ifPresent(txn -> ledgerOperations.refund(transactionsServices.getAndLockTransaction(txn.getId()), reversal, reason));
    }

    // Money received is credited whichever gateway reports it; the ledger never credits twice
    public void checkoutPaid(String reference, BigDecimal paidAmount, String paidCurrency) {
        findTransaction(reference).ifPresent(txn -> {
            if (ledgerOperations.creditFunding(transactionsServices.getAndLockTransaction(txn.getId()), paidAmount, paidCurrency)) {
                transactionRepository.findById(txn.getId()).ifPresent(cardVaultService::captureAfterTopup);
            }
        });
    }

    public void checkoutFailed(String reference, Datatypes.Gateway gateway, String reason) {
        findPayout(reference, gateway).ifPresent(txn -> ledgerOperations.failFunding(transactionsServices.getAndLockTransaction(txn.getId()), reason));
    }

    // A failure or success only counts when it comes from the gateway the payment is currently with:
    // a late message from a gateway we failed over from must not touch the payment
    private Optional<TransactionModel> findPayout(String reference, Datatypes.Gateway gateway) {
        return findTransaction(reference).filter(txn -> {
            boolean current = txn.getGateway() == gateway;
            if (!current) {
                log.warn("{} message about {} ignored: the payment is with {}", gateway, reference, txn.getGateway());
            }
            return current;
        });
    }

    private Optional<TransactionModel> findTransaction(String reference) {
        if (reference == null || reference.isBlank()) {
            log.warn("Webhook without a reference - ignored");
            return Optional.empty();
        }
        UUID id = LedgerOperations.transactionIdFromReference(reference);
        Optional<TransactionModel> txn = id == null
                ? transactionRepository.findByExternalReferenceId(reference)
                : transactionRepository.findById(id);
        if (txn.isEmpty()) {
            txn = transactionRepository.findByInternalReferenceId(reference);
        }
        if (txn.isEmpty()) {
            log.warn("Webhook for unknown reference {} - acknowledged and ignored", reference);
        }
        return txn;
    }

    private String text(JsonNode node, String field) {
        return node.path(field).asString("");
    }
}
