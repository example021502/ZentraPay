package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.gateway.FlutterwaveTransferResponseDTO;
import com.zentrapay.backend.dto.gateway.PaystackTransferResponseDTO;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.services.bank.BankCatalogService;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.gateway.FlutterwaveServices;
import com.zentrapay.backend.services.gateway.GatewayServices;
import com.zentrapay.backend.services.gateway.PaystackServices;
import com.zentrapay.backend.services.mobilemoney.MobileMoneyCatalogService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

/**
 * Delivers a national bank or mobile money payment: Paystack first, Flutterwave as the failover.
 * <p>
 * The failover happens only when Paystack definitely did not accept the payment. If its answer is
 * unknown (timeout, server error) the payment may still go through, so it stays PENDING on Paystack
 * for the webhook or the reconciliation job: sending it again elsewhere could pay twice.
 * <p>
 * Not transactional on purpose: the debit is committed before this runs, and no database connection
 * is held while a gateway is being called.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class NationalPayoutService {

    // Transfer statuses meaning the gateway will not pay
    private static final Set<String> REFUSED = Set.of("failed", "reversed", "abandoned", "blocked", "rejected", "error");
    private static final Set<String> SETTLED = Set.of("success", "successful");

    public record Payout(Datatypes.PayoutType type, String countryCode, String currency,
                         UUID institutionId, String institutionCode, String institutionName,
                         String accountNumber, String accountName, BigDecimal amount, String purpose) {
    }

    private record Accepted(String transferCode, boolean settled) {
    }

    private final GatewayServices gatewayServices;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;
    private final BankCatalogService bankCatalogService;
    private final MobileMoneyCatalogService mobileMoneyCatalogService;
    private final LedgerOperations ledgerOperations;

    // Checked before any money is taken: at least one national gateway must know the destination
    public void requireDeliverable(Payout payout) {
        if (gatewayServices.nationalGateways().stream().noneMatch(g -> codeFor(g, payout) != null)) {
            throw new IllegalArgumentException(payout.type() == Datatypes.PayoutType.BANK
                    ? "This bank cannot receive transfers right now"
                    : "This mobile money network cannot receive transfers right now");
        }
    }

    // Sends a payment that has already been debited, and returns it's up to date state
    public TransactionModel send(TransactionModel debited, Payout payout) {
        String reference = LedgerOperations.gatewayReference(debited);
        String lastReason = "No payment provider could accept this payment";

        for (Datatypes.Gateway gateway : gatewayServices.nationalGateways()) {
            String code = codeFor(gateway, payout);
            if (code == null) {
                continue;
            }
            String recipientCode = null;
            if (gateway == Datatypes.Gateway.PAYSTACK) {
                try {
                    recipientCode = gatewayServices.paystackRecipientCode(debited.getSenderId(), payout.type(),
                            payout.countryCode(), payout.institutionName(), code, payout.currency(),
                            payout.accountNumber(), payout.accountName());
                } catch (RuntimeException e) {
                    // Nothing has been sent yet, so moving on to the next gateway is safe
                    log.warn("Payout {}: {} could not register the recipient: {}", reference, gateway, e.getMessage());
                    lastReason = gateway + ": " + e.getMessage();
                    continue;
                }
            }

            // Committed before the call. If the payment was closed meanwhile (webhook), stop here
            TransactionModel current = transactionsServices.save(ledgerOperations.assignGateway(transactionsServices.getAndLockTransaction(debited.getId()), gateway));
            if (current.getStatus() != Datatypes.TransactionStatus.INITIATED) {
                return current;
            }
            try {
                Accepted accepted = gateway == Datatypes.Gateway.PAYSTACK
                        ? viaPaystack(payout, recipientCode, reference)
                        : viaFlutterwave(payout, code, reference);
                return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference,
                        accepted.transferCode(), accepted.settled());
            } catch (PaymentGatewayException e) {
                if (e.isOutcomeUnknown()) {
                    log.warn("Payout {}: outcome on {} unknown, kept PENDING: {}", reference, gateway, e.getMessage());
                    return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, null, false);
                }
                log.warn("Payout {}: {} refused: {}", reference, gateway, e.getMessage());
                lastReason = e.getMessage();
            } catch (RuntimeException e) {
                log.error("Payout {}: unexpected error on {}, kept PENDING", reference, gateway, e);
                return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, null, false);
            }
        }

        if (!ledgerOperations.refund(transactionsServices.getAndLockTransaction(debited.getId()), false, lastReason)) {
            return transactionsServices.getTransaction(debited.getId());
        }
        throw new PaymentGatewayException(
                "The payment could not be completed and your money has been returned to your account.");
    }

    private Accepted viaPaystack(Payout payout, String recipientCode, String reference) {
        PaystackTransferResponseDTO response = paystackServices.transfer(
                payout.amount(), payout.currency(), recipientCode, payout.purpose(), reference);
        if (response == null) {
            throw PaymentGatewayException.unknownOutcome("Paystack returned no answer", null);
        }
        if (!Boolean.TRUE.equals(response.status())) {
            throw new PaymentGatewayException("Paystack refused the transfer: " + response.message());
        }
        if (response.data() == null) {
            throw PaymentGatewayException.unknownOutcome("Paystack returned no transfer details", null);
        }
        String status = lower(response.data().status());
        if (REFUSED.contains(status)) {
            throw new PaymentGatewayException("Paystack transfer " + status);
        }
        if ("otp".equals(status)) {
            // It could still be approved on the Paystack dashboard, so it must not be sent elsewhere
            log.warn("Paystack is waiting for an OTP on {}. Disable transfer OTP in the Paystack dashboard "
                    + "for payouts to complete automatically.", reference);
        }
        return new Accepted(response.data().transferCode(), SETTLED.contains(status));
    }

    private Accepted viaFlutterwave(Payout payout, String bankCode, String reference) {
        FlutterwaveTransferResponseDTO response = flutterwaveServices.transfer(payout.amount(), payout.currency(),
                bankCode, payout.accountNumber(), payout.accountName(), payout.institutionName(),
                payout.purpose(), reference);
        if (response == null) {
            throw PaymentGatewayException.unknownOutcome("Flutterwave returned no answer", null);
        }
        if (!"success".equalsIgnoreCase(response.status())) {
            throw new PaymentGatewayException("Flutterwave refused the transfer: " + response.message());
        }
        if (response.data() == null) {
            throw PaymentGatewayException.unknownOutcome("Flutterwave returned no transfer details", null);
        }
        String status = lower(response.data().status());
        if (REFUSED.contains(status)) {
            throw new PaymentGatewayException("Flutterwave transfer " + status);
        }
        String id = response.data().id() == null ? null : String.valueOf(response.data().id());
        return new Accepted(id, SETTLED.contains(status));
    }

    private String codeFor(Datatypes.Gateway gateway, Payout payout) {
        if (payout.type() == Datatypes.PayoutType.BANK) {
            return bankCatalogService
                    .findBank(payout.institutionId(), payout.institutionCode(), payout.countryCode())
                    .map(bank -> bankCatalogService.codeOnGateway(bank, gateway, payout.countryCode()))
                    .orElse(null);
        }
        return mobileMoneyCatalogService
                .findProvider(payout.institutionId(), payout.institutionCode(), payout.countryCode())
                .map(network -> mobileMoneyCatalogService.codeOnGateway(network, gateway))
                .orElse(null);
    }

    private static String lower(String value) {
        return value == null ? "" : value.toLowerCase(Locale.ROOT);
    }
}
