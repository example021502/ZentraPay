package com.zentrapay.backend.services.remit;

import com.zentrapay.backend.dto.gateway.OnAfriqTransferResponseDTO;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.services.bank.BankCatalogService;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.gateway.GatewayServices;
import com.zentrapay.backend.services.gateway.OnafriqServices;
import com.zentrapay.backend.services.mobilemoney.MobileMoneyCatalogService;
import com.zentrapay.backend.services.LedgerOperations;
import com.zentrapay.backend.services.transaction.TransactionsServicesReference;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Delivers a cross-border bank or mobile money payout through Onafriq, the only cross-border gateway.
 * Not transactional: the debit is committed before this runs.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class CrossBorderPayoutService {

    private static final String RETURNED =
            "The payment could not be completed and your money has been returned to your account.";

    public record Payout(Datatypes.PayoutType type, String countryCode, String currency,
                         UUID institutionId, String institutionCode,
                         String accountNumber, String accountName, BigDecimal amount, String purpose) {
    }

    private final GatewayServices gatewayServices;
    private final OnafriqServices onafriqServices;
    private final BankCatalogService bankCatalogService;
    private final MobileMoneyCatalogService mobileMoneyCatalogService;
    private final LedgerOperations ledgerOperations;
    private final TransactionsServicesReference transactionsServices;

    // Checked before any money is taken
    public void requireDeliverable(Payout payout) {
        if (!onafriqServices.isConfigured() || !gatewayServices.isEnabled(Datatypes.Gateway.ONAFRIQ)) {
            throw new IllegalArgumentException("Cross-border payouts to bank accounts and mobile money wallets "
                    + "are not available yet. You can send to a ZentraPay user in that country.");
        }
        if (codeFor(payout) == null) {
            throw new IllegalArgumentException(payout.type() == Datatypes.PayoutType.BANK
                    ? "This bank cannot receive cross-border transfers right now"
                    : "This mobile money network cannot receive cross-border transfers right now");
        }
    }

    // Sends a payment that has already been debited, and returns it's up to date state
    public TransactionModel send(TransactionModel debited, Payout payout) {
        String reference = LedgerOperations.gatewayReference(debited);
        Datatypes.Gateway gateway = Datatypes.Gateway.ONAFRIQ;
        TransactionModel current = transactionsServices.save(ledgerOperations.assignGateway(transactionsServices.getAndLockTransaction(debited.getId()), gateway));
        if (current.getStatus() != Datatypes.TransactionStatus.INITIATED) {
            return current;
        }

        String recipientId;
        try {
            recipientId = onafriqServices.createRecipient(
                    payout.type() == Datatypes.PayoutType.BANK ? "bank" : "mobile_money",
                    payout.countryCode(), payout.accountName(), payout.accountNumber(), codeFor(payout),
                    payout.currency());
        } catch (RuntimeException e) {
            // No money was sent yet, so it is safe to give it back
            return refund(debited, e.getMessage());
        }

        try {
            OnAfriqTransferResponseDTO response = onafriqServices.sendTransfer(
                    payout.amount(), recipientId, payout.currency(), payout.purpose(), reference);
            if (response == null) {
                throw PaymentGatewayException.unknownOutcome("Onafriq returned no answer", null);
            }
            if (!Boolean.TRUE.equals(response.success())) {
                throw new PaymentGatewayException("Onafriq refused the transfer: " + response.message());
            }
            String externalCode = response.data() == null ? null : response.data().txRef();
            // Accepted: the webhook tells us when it has been paid out
            return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, externalCode, false);
        } catch (PaymentGatewayException e) {
            if (e.isOutcomeUnknown()) {
                log.warn("Payout {}: outcome on Onafriq unknown, kept PENDING: {}", reference, e.getMessage());
                return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, null, false);
            }
            return refund(debited, e.getMessage());
        } catch (RuntimeException e) {
            log.error("Payout {}: unexpected error on Onafriq, kept PENDING", reference, e);
            return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, null, false);
        }
    }

    private TransactionModel refund(TransactionModel debited, String reason) {
        log.warn("Cross-border payout {} failed: {}", debited.getInternalReferenceId(), reason);
        if (!ledgerOperations.refund(transactionsServices.getAndLockTransaction(debited.getId()), false, reason)) {
            return transactionsServices.getTransaction(debited.getId());
        }
        throw new PaymentGatewayException(RETURNED);
    }

    private String codeFor(Payout payout) {
        if (payout.type() == Datatypes.PayoutType.BANK) {
            return bankCatalogService
                    .findBank(payout.institutionId(), payout.institutionCode(), payout.countryCode())
                    .map(bank -> bankCatalogService.codeOnGateway(bank, Datatypes.Gateway.ONAFRIQ, payout.countryCode()))
                    .orElse(null);
        }
        return mobileMoneyCatalogService
                .findProvider(payout.institutionId(), payout.institutionCode(), payout.countryCode())
                .map(network -> mobileMoneyCatalogService.codeOnGateway(network, Datatypes.Gateway.ONAFRIQ))
                .orElse(null);
    }
}
