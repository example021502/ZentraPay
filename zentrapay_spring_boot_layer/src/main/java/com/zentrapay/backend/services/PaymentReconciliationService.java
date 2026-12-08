package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.gateway.GatewayChargeStatus;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.gateway.FlutterwaveServices;
import com.zentrapay.backend.services.gateway.PaystackServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Locale;

// Asks the gateways about payments that stayed open, in case a webhook never arrived
@Slf4j
@Service
@RequiredArgsConstructor
public class PaymentReconciliationService {


    private static final int BATCH_SIZE = 50;

    private final TransactionRepository transactionRepository;
    private final PaymentWebhookService webhookService;
    private final LedgerOperations ledgerOperations;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;
    private final TransactionsServicesReference transactionsServices;

    @Value("${app.reconcile.grace-minutes:10}")
    private long graceMinutes;

    @Scheduled(fixedDelayString = "${app.reconcile.interval-ms:300000}", initialDelayString = "${app.reconcile.initial-delay-ms:120000}")
    public void reconcileOpenPayments() {
        LocalDateTime cutoff = LocalDateTime.now().minusMinutes(graceMinutes);
        List<TransactionModel> open = transactionRepository.findOpenBefore(
                List.of(Datatypes.TransactionStatus.INITIATED, Datatypes.TransactionStatus.PENDING),
                cutoff, PageRequest.of(0, BATCH_SIZE));
        if (open.isEmpty()) {
            return;
        }
        log.info("Reconciliation: checking {} open payment(s)", open.size());
        for (TransactionModel txn : open) {
            try {
                reconcile(txn);
            } catch (Exception e) {
                log.warn("Reconciliation: could not check {}: {}", txn.getInternalReferenceId(), e.getMessage());
            }
        }
    }

    private void reconcile(TransactionModel txn) {
        boolean funding = switch (txn.getTransactionType()) {
            case WALLET_FUNDING -> true;
            default -> false;
        };
        if (txn.getGateway() == null) {
            // The gateway is recorded before it is called, so no gateway means nothing was ever sent
            if (funding) {
                ledgerOperations.failFunding(transactionsServices.getAndLockTransaction(txn.getId()), "The checkout was never started");
            } else {
                ledgerOperations.refund(transactionsServices.getAndLockTransaction(txn.getId()), false, "The payment was never sent");
            }
            return;
        }
        if (txn.getTransactionType() == Datatypes.TransactionType.BILL_PAYMENT) {
            log.warn("Reconciliation: bill payment {} is still {} - needs manual review",
                    txn.getInternalReferenceId(), txn.getStatus());
            return;
        }
        if (funding) {
            reconcileFunding(txn);
        } else {
            reconcilePayout(txn);
        }
    }

    private void reconcileFunding(TransactionModel txn) {
        String reference = LedgerOperations.gatewayReference(txn);
        boolean stale = txn.getCreatedAt() != null && txn.getCreatedAt().isBefore(LocalDateTime.now().minusDays(1));
        GatewayChargeStatus status;
        try {
            status = switch (txn.getGateway()) {
                case PAYSTACK -> paystackServices.chargeStatus(reference);
                case FLUTTERWAVE -> flutterwaveServices.chargeStatus(reference);
                case ONAFRIQ -> null;
            };
        } catch (PaymentGatewayException e) {
            if (!e.isOutcomeUnknown() && stale) {
                ledgerOperations.failFunding(transactionsServices.getAndLockTransaction(txn.getId()), "Checkout was never completed");
            }
            return;
        }
        if (status == null) {
            return;
        }
        if (status.successful()) {
            webhookService.checkoutPaid(reference, status.amount(), status.currency());
        } else if (status.finalFailure() || stale) {
            ledgerOperations.failFunding(transactionsServices.getAndLockTransaction(txn.getId()), "Checkout was not completed");
        }
    }

    private void reconcilePayout(TransactionModel txn) {
        Datatypes.Gateway gateway = txn.getGateway();
        String reference = LedgerOperations.gatewayReference(txn);
        String status;
        try {
            status = switch (gateway) {
                case PAYSTACK -> paystackServices.transferStatus(reference);
                case FLUTTERWAVE -> flutterwaveServices.transferStatus(reference);
                case ONAFRIQ -> "unknown";
            };
        } catch (PaymentGatewayException e) {
            if (!e.isOutcomeUnknown() && txn.getStatus() == Datatypes.TransactionStatus.INITIATED) {
                log.warn("Reconciliation: {} is unknown to {} - refunding", txn.getInternalReferenceId(), gateway);
                webhookService.payoutFailed(reference, gateway, false, "Transfer was never received by " + gateway);
            }
            return;
        }
        switch (status.toLowerCase(Locale.ROOT)) {
            case "success", "successful" -> webhookService.payoutSucceeded(reference, gateway);
            case "failed" -> webhookService.payoutFailed(reference, gateway, false, gateway + ": transfer failed");
            case "reversed" -> webhookService.payoutFailed(reference, gateway, true, gateway + ": transfer reversed");
            default -> log.info("Reconciliation: {} is still {} at {}", txn.getInternalReferenceId(), status, gateway);
        }
    }
}
