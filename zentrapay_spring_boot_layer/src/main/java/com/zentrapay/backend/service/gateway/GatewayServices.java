package com.zentrapay.backend.service.gateway;

import com.zentrapay.backend.dto.gateway.FlutterwaveTransferResponseDTO;
import com.zentrapay.backend.dto.gateway.PaystackTransferResponseDTO;
import com.zentrapay.backend.dto.payment.TransactionRequest;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.GatewayCustomerRepository;
import com.zentrapay.backend.repository.GatewayRecipientsRepository;
import com.zentrapay.backend.repository.GatewayRepository;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.common.Utils;
import com.zentrapay.backend.service.transaction.TransactionsServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;
import java.util.UUID;

/**
 * The gateway "brain": decides WHICH gateways a payment may use and keeps our
 * gateway customers and recipients in sync with them.
 *
 * <p><b>Routing</b> (primary first, then the failover):
 * <ul>
 *   <li>national payments      : Paystack (primary) -> Flutterwave (secondary), narrowed to the gateways that
 *       serve the user's country when the gateway directory lists them</li>
 *   <li>cross-border payments  : Onafriq only</li>
 * </ul>
 *
 * <p><b>Customer / recipient rule</b>: a recipient is always created on the SAME
 * gateway as the customer it belongs to. So the flow for one gateway is always:
 * <pre>
 *   getOrCreateCustomer(user, gateway)  ->  getOrCreateRecipient(customer, destination)
 * </pre>
 * Both are cached in {@code gateway_customers} / {@code gateway_recipients}, so the
 * gateway is only called the first time a user or a destination is seen.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class GatewayServices {

    private final GatewayRepository gatewayRepository;
    private final GatewayCustomerRepository gatewayCustomerRepository;
    private final GatewayRecipientsRepository gatewayRecipientsRepository;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;
    private final OnafriqServices onafriqServices;
    private final TransactionsServices transactionsServices;

    // ------------------------------------------------------------------
    // Routing
    // ------------------------------------------------------------------

    /**
     * Same, narrowed to the gateways that serve {@code countryCode} (the nation of the user / payee).
     * Domestic: Paystack first, Flutterwave second - but a gateway the directory says does not operate in
     * that country is left out, so e.g. a country only Flutterwave serves goes straight to Flutterwave.
     * When the directory has no gateway list for the country the standard order is used as it is.
     * Cross-border: Onafriq only.
     */
    public GatewayModel gatewaysFor(String gateway) {
        return gatewayRepository.getGatewayByNameIgnoreCase(gateway)
                .filter(GatewayModel::isActive)
                .orElseThrow(() -> new RuntimeException("Gateway not found."));
    }

    /**
     * The gateway enum for a gateway row.
     */
    public Datatypes.Gateway nameOf(GatewayModel gateway) {
        return Datatypes.Gateway.valueOf(gateway.getName().toUpperCase());
    }

    /**
     * The gateway row for a gateway name.
     */
    public GatewayModel gatewayByName(Datatypes.Gateway name) {
        return gatewayRepository.findByProviderNameIgnoreCase(name.name())
                .filter(GatewayModel::isActive)
                .orElseThrow(() -> new PaymentGatewayException(name + " is not available right now"));
    }

    /**
     * The gateway row for a gateway id.
     */
    public GatewayModel gatewayById(UUID gatewayId) {
        return gatewayRepository.findById(gatewayId)
                .filter(GatewayModel::isActive)
                .orElseThrow(() -> new ResourceNotFoundException("Gateway not found"));
    }

    // ------------------------------------------------------------------
    // Customers
    // ------------------------------------------------------------------

    /**
     * Returns the user's customer on this gateway, creating it on the gateway
     * the first time. (No DB transaction is held open during the gateway call.)
     */
    public GatewayCustomerModel getCustomer(UUID userId, String institutionName, String institutionCode, Datatypes.Gateway gateway, String email) {
        return gatewayCustomerRepository.getCustomerByUserIdAndInstitutionCodeAndInstitutionNameAndGatewayAndEmail(
                        userId,
                        institutionName,
                        institutionCode,
                        gateway,
                        email
                )
                .orElse(null);
    }

    public GatewayCustomerModel createCustomer(UUID userId, String email, String firstName, String lastName, String phoneNumber) {
        log.info("==== CREATING CUSTOMER ON PAYSTACK... ====");
        Map<String, Object> c = paystackServices.createCustomer(email, firstName, lastName, phoneNumber);
        return updateCustomerTable(
                userId,
                firstName + " " + lastName,
                (Datatypes.Gateway) c.get("gateway"),
                email,
                (String) c.get("customerCode"),
                phoneNumber
        );
    }

    private GatewayCustomerModel updateCustomerTable(
            UUID userId,
            String name,
            Datatypes.Gateway gateway,
            String email,
            String gatewayCustomerCode,
            String phoneNumber
    ) {
        GatewayCustomerModel customer = new GatewayCustomerModel();
        customer.setUserId(userId);
        customer.setName(name);
        customer.setGateway(gateway);
        customer.setEmail(email);
        customer.setPhoneNumber(phoneNumber);
        customer.setGatewayCustomerCode(gatewayCustomerCode);

        return gatewayCustomerRepository.save(customer);

    }


    // ------------------------------------------------------------------
    // Recipients
    // ------------------------------------------------------------------

    /**
     * Returns the recipient for this destination on the customer's gateway, creating
     * it on that gateway the first time. The recipient is always linked to the
     * given customer, so customer and recipient can never be on different gateways.
     */
    public GatewayRecipientsModel getRecipient(
            String AccountName,
            String accountIdentifier,
            String channelCode,
            String currencyCode,
            String institutionName
    ) {
        return gatewayRecipientsRepository
                .findRecipientByAccountNameAndAccountIdentifierAndChannelCodeAndCurrencyCodeAndInstitutionName(
                        AccountName,
                        accountIdentifier,
                        channelCode,
                        currencyCode,
                        institutionName
                )
                .orElse(null);
    }

    @Transactional(readOnly = true)
    public GatewayRecipientsModel createRecipient(
            UUID userId,
            Datatypes.PayoutType payoutType,
            String railType,
            String institutionName,
            String currency,
            String institutionCode,
            String accountIdentifier,
            String accountName
    ) {
        Map<String, Object> recipient = paystackServices.createRecipient(
                railType,
                accountName,
                accountIdentifier,
                institutionCode,
                institutionName,
                currency
        );


        return updateGatewayRecipientTable(
                userId,
                payoutType,
                railType,
                institutionName,
                institutionCode,
                currency,
                accountIdentifier,
                accountName,
                (String) recipient.get("recipientCode"),
                (Datatypes.Gateway) recipient.get("gateway")
        );

    }

    private GatewayRecipientsModel updateGatewayRecipientTable(
            UUID userId,
            Datatypes.PayoutType payoutType,
            String railType,
            String institutionName,
            String institutionCode,
            String currency,
            String accountIdentifier,
            String accountName,
            String recipientCode,
            Datatypes.Gateway gateway
    ) {
        GatewayRecipientsModel r = new GatewayRecipientsModel();
        r.setUserId(userId);
        r.setPayoutType(payoutType);
        r.setRailType(railType);
        r.setGateway(gateway);
        r.setInstitutionName(institutionName);
        r.setInstitutionCode(institutionCode);
        r.setCurrency(currency);
        r.setAccountIdentifier(accountIdentifier);
        r.setAccountName(accountName);
        r.setGatewayRecipientCode(recipientCode);

        return gatewayRecipientsRepository.save(r);
    }

    // Orchestrates outbound payout via Paystack primary with automatic Flutterwave failover
    public TransactionModel sendTransfer(
            TransactionRequest req,
            GatewayRecipientsModel recipient,
            GatewayCustomerModel customer,
            String reason,
            String idempotencyReference
    ) {
        log.info("===== MAKING A TRANSFER | ref={} | currency={} | amount={} =====",
                idempotencyReference, req.transfer().currencyCode(), req.transfer().amount());

        String normalizedPurpose = (reason == null || reason.isBlank()) ? "Bank Transfer" : reason;
        String paystackReference = idempotencyReference + "_ps";
        TransactionRequest.TransferDetails transfer = req.transfer();
        try {
            // 1. Primary attempt via Paystack
            PaystackTransferResponseDTO paystackResponse = paystackServices.transfer(
                    transfer.amount(),
                    transfer.currencyCode(),
                    recipient,
                    normalizedPurpose,
                    paystackReference
            );

            if (paystackResponse != null
                    && Boolean.TRUE.equals(paystackResponse.status())
                    && paystackResponse.data() != null) {

                String paystackStatus = String.valueOf(paystackResponse.data().status()).toLowerCase();

                // Non-failed states: "success" is settled; "pending"/"received" await webhook confirmation
                if ("success".equals(paystackStatus) || "pending".equals(paystackStatus) || "received".equals(paystackStatus)) {
                    return transactionsServices.addNew(
                            Utils.getRandomId(Utils.getInternalReferencePrefix),
                            paystackReference,
                            paystackResponse.data().transferCode(),
                            idempotencyReference,
                            transfer.amount(),
                            null,
                            null,
                            null,
                            transfer.currencyCode(),
                            recipient.getCurrency(),
                            transfer.amount(),
                            "success".equals(paystackStatus) ? Datatypes.TransactionStatus.SUCCESS : Datatypes.TransactionStatus.PENDING,
                            req.transactionType(),
                            Datatypes.Gateway.PAYSTACK,
                            customer.getUserId(),
                            customer.getName(),
                            customer.getEmail(),
                            customer.getPhoneNumber(),
                            null,
                            null,
                            null,
                            null,
                            recipient.getAccountIdentifier(),
                            normalizedPurpose,
                            null,
                            null
                    );
                }

                // Conclusive failure statuses ("failed", "reversed", "blocked", "rejected", "abandoned", or server-blocked "otp")
                log.warn("Paystack transfer returned non-processable status '{}' for ref={}. Failing over to Flutterwave.",
                        paystackStatus, idempotencyReference);
            } else {
                log.warn("Paystack transfer rejected or returned empty data for ref={}. Failing over to Flutterwave.",
                        idempotencyReference);
            }
        } catch (Exception ex) {
            // Network timeout, 5xx, or gateway rejection on Paystack triggers failover
            log.warn("Paystack transfer threw exception for ref={}: {}. Failing over to Flutterwave.",
                    idempotencyReference, ex.getMessage());
        }

        // 2. Failover attempt via Flutterwave
        String flutterwaveReference = idempotencyReference + "_fw";
        try {
            FlutterwaveTransferResponseDTO flwResponse = flutterwaveServices.transfer(
                    transfer.amount(),
                    transfer.currencyCode(),
                    recipient,
                    normalizedPurpose,
                    flutterwaveReference
            );

            if (flwResponse == null
                    || !"success".equalsIgnoreCase(flwResponse.status())
                    || flwResponse.data() == null) {
                String errorMsg = flwResponse == null ? "no response" : flwResponse.message();
                log.warn("==== FLUTTERWAVE TRANSFER FAILED: {} =====", errorMsg);
                throw new RuntimeException("Flutterwave failover transfer rejected. Try again later. ");
            }

            String flwStatus = String.valueOf(flwResponse.data().status()).toUpperCase();
            if ("FAILED".equals(flwStatus) || "REVERSED".equals(flwStatus)) {
                log.warn("==== FLUTTERWAVE TRANSFER FAILED WITH STATUS: {} =====", flwStatus);
                throw new RuntimeException("Flutterwave failover transfer failed with status: " + flwStatus);
            }

            // Flutterwave returns "NEW" or "PENDING" on initiation and "SUCCESSFUL" when settled
            Datatypes.TransactionStatus txStatus = "SUCCESSFUL".equalsIgnoreCase(flwStatus)
                    ? Datatypes.TransactionStatus.SUCCESS
                    : Datatypes.TransactionStatus.PENDING;

            String providerTransferId = flwResponse.data().id() != null
                    ? String.valueOf(flwResponse.data().id())
                    : flutterwaveReference;

            assert flwResponse.data().id() != null;
            return transactionsServices.addNew(
                    Utils.getRandomId(Utils.getInternalReferencePrefix),
                    paystackReference,
                    providerTransferId,
                    idempotencyReference,
                    transfer.amount(),
                    null,
                    null,
                    null,
                    transfer.currencyCode(),
                    recipient.getCurrency(),
                    transfer.amount(),
                    txStatus,
                    req.transactionType(),
                    Datatypes.Gateway.PAYSTACK,
                    customer.getUserId(),
                    customer.getName(),
                    customer.getEmail(),
                    customer.getPhoneNumber(),
                    null,
                    null,
                    null,
                    null,
                    recipient.getAccountIdentifier(),
                    normalizedPurpose,
                    null,
                    null
            );

        } catch (RuntimeException ex) {
            log.error("Both Paystack and Flutterwave failed for transfer ref={}", idempotencyReference, ex);
            throw ex;
        } catch (Exception ex) {
            log.error("Unexpected error during Flutterwave failover for ref={}", idempotencyReference, ex);
            throw new RuntimeException("Transfer failed on both Paystack and Flutterwave: " + ex.getMessage(), ex);
        }
    }


}
