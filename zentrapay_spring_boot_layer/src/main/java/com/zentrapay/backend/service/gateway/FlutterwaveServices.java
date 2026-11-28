package com.zentrapay.backend.service.gateway;

import com.zentrapay.backend.dto.gateway.*;
import com.zentrapay.backend.entity.GatewayCustomerModel;
import com.zentrapay.backend.entity.GatewayRecipientsModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.service.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.databind.JsonNode;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Flutterwave v3 API calls - the FAILOVER gateway (national and international).
 * This class only talks to Flutterwave; deciding WHEN to use it is done by
 * GatewayServices / BankTransferServices.
 *
 * <p>Flutterwave amounts are in major units (10.50 GHS = 10.50), unlike Paystack.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class FlutterwaveServices {

    private static final String GATEWAY = "Flutterwave";


    private final GatewayHttp http;

    @Value("${flutterwave.base-url}")
    String baseUrl;
    @Value("${flutterwave.secret-key}")
    String secretKey;
    @Value("${flutterwave.redirect-url:}")
    String redirectUrl;
    @Value("${flutterwave.webhook-url}")
    String webhookUrl;


    // ------------------------------------------------------------------
    // Customers
    // ------------------------------------------------------------------

    /**
     * Creates the customer on Flutterwave and returns its id.
     *
     * <p>Flutterwave v3 identifies a payer by email, so if the customer endpoint
     * is not available for this account the email itself is used as the customer
     * reference ("local:email") instead of blocking the failover.
     */
    public Map<String, Object> createCustomer(
            String email,
            String firstName,
            String lastName,
            String phoneNumber
    ) {
        log.info("==== CREATING CUSTOMER ON FLUTTERWAVE... ====");
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("email", email);
        body.put("name", (firstName + " " + lastName).trim());
        if (phoneNumber != null && !phoneNumber.isBlank()) {
            body.put("phonenumber", phoneNumber);
        }

        try {
            FlutterwaveCustomerResponseDTO response = http.post(GATEWAY, baseUrl + "/customers", secretKey, body, FlutterwaveCustomerResponseDTO.class);
            if (response != null && "success".equalsIgnoreCase(response.status()) && response.data() != null && response.data().id() != null) {
                Map<String, Object> c = new HashMap<>();
                c.put("gateway", Datatypes.Gateway.FLUTTERWAVE);
                c.put("customerCode", response.data().id());
                return c;
            }
            log.warn("Flutterwave customer reply had no id ({}), using the email as reference", response == null ? "no response" : response.message());
            throw new RuntimeException("Customer creation failed.");
        } catch (PaymentGatewayException e) {
            log.warn("Flutterwave customer create failed ({}), using the email as reference", e.getMessage());
            throw new RuntimeException("Customer creation failed.");
        }
    }


    // ------------------------------------------------------------------
    // Beneficiaries (recipients)
    // ------------------------------------------------------------------

    /**
     * Registers a bank account / mobile-money wallet and returns its beneficiary id.
     */
    public Map<String, Object> createRecipient(
            String accountName,
            String accountIdentifier,
            String institutionCode,
            String institutionName,
            String currencyCode
    ) {
        log.info("===== CREATING RECIPIENT ON FLUTTERWAVE... =====");
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("account_number", accountIdentifier);
        body.put("bank_name", institutionName);
        body.put("beneficiary_name", accountName);
        body.put("currency", currencyCode);
        body.put("account_bank", institutionCode);

        try {
            FlutterwaveRecipientResponseDTO response = http.post(GATEWAY, baseUrl + "/beneficiaries", secretKey, body, FlutterwaveRecipientResponseDTO.class);
            if (response != null && "success".equalsIgnoreCase(response.status()) && response.data() != null && response.data().id() != null) {
                Map<String, Object> r = new HashMap<>();
                r.put("gateway", Datatypes.Gateway.FLUTTERWAVE);
                r.put("recipientCode", response.data().id());
                return r;
            }
            log.warn("===== CUSTOMER CREATION FAILED ON FLUTTERWAVE =====");
            throw new RuntimeException("Customer creation failed.");
        } catch (PaymentGatewayException e) {
            log.warn("===== CUSTOMER CREATION FAILED ON FLUTTERWAVE =====");
            throw new RuntimeException("Customer creation failed.");
        }
    }

    // ------------------------------------------------------------------
    // Transfers (payouts)
    // ------------------------------------------------------------------

    // Executes an outbound transfer on Flutterwave using the recipient's bank/MoMo details
    public FlutterwaveTransferResponseDTO transfer(
            BigDecimal amount,
            String currencyCode,
            GatewayRecipientsModel recipient,
            String reason,
            String reference
    ) {
        log.info("Executing Flutterwave transfer | ref={} | channelCode={} | amount={} {}",
                reference, recipient.getInstitutionCode(), amount, currencyCode);

        Map<String, Object> body = new LinkedHashMap<>();
        body.put("account_bank", recipient.getInstitutionCode());
        body.put("account_number", recipient.getAccountIdentifier());
        body.put("amount", amount);
        body.put("currency", currencyCode);
        body.put("reference", reference);
        body.put("narration", (reason == null || reason.isBlank()) ? "Bank Transfer" : reason);

        // Include beneficiary_name and bank_name when available on the recipient record
        if (recipient.getAccountName() != null && !recipient.getAccountName().isBlank()) {
            body.put("beneficiary_name", recipient.getAccountName());
        }
        if (recipient.getInstitutionName() != null && !recipient.getInstitutionName().isBlank()) {
            body.put("bank_name", recipient.getInstitutionName());
        }

        // Send transfer request to Flutterwave and deserialize into FlutterwaveTransferResponseDTO
        return http.post(
                GATEWAY,
                baseUrl + "/v3/transfers",
                secretKey,
                body,
                FlutterwaveTransferResponseDTO.class
        );
    }

    /**
     * Asks Flutterwave for the status of a transfer (SUCCESSFUL / PENDING / FAILED ...).
     */
    public String transferStatus(String reference) {
        JsonNode response = http.get(GATEWAY, baseUrl + "/transfers?reference=" + reference, secretKey, JsonNode.class);
        JsonNode first = response == null ? null : response.path("data").path(0);
        return first == null || first.path("status").isMissingNode() ? "unknown" : first.path("status").asString().toUpperCase();
    }

    // ------------------------------------------------------------------
    // Checkout (wallet funding)
    // ------------------------------------------------------------------

    /**
     * Starts a hosted checkout the user pays on.
     */
    public GatewayCheckoutResult initializeCheckout(String email, String fullName, String phoneNumber,
                                                    BigDecimal amount, String currency, String reference) {
        log.info("Flutterwave: checkout ref={} amount={} {}", reference, amount, currency);
        Map<String, Object> customer = new LinkedHashMap<>();
        customer.put("email", email);
        customer.put("name", fullName);
        if (phoneNumber != null && !phoneNumber.isBlank()) {
            customer.put("phonenumber", phoneNumber);
        }

        Map<String, Object> body = new LinkedHashMap<>();
        body.put("tx_ref", reference);
        body.put("amount", amount);
        body.put("currency", currency);
        body.put("customer", customer);
        if (redirectUrl != null && !redirectUrl.isBlank()) {
            body.put("redirect_url", redirectUrl);
        }

        FlutterwavePaymentResponseDTO response = http.post(GATEWAY, baseUrl + "/payments", secretKey, body, FlutterwavePaymentResponseDTO.class);
        if (response == null || !"success".equalsIgnoreCase(response.status()) || response.data() == null) {
            throw new PaymentGatewayException("Flutterwave checkout rejected: " + (response == null ? "no response" : response.message()));
        }
        return new GatewayCheckoutResult(response.data().link(), null);
    }

    /**
     * Asks Flutterwave what happened to a checkout (used when the webhook never arrived). When the customer
     * paid with a card and card tokenization is on for the account, the reply carries the reusable token.
     */
    public GatewayChargeStatus chargeStatus(String reference) {
        JsonNode data = http.get(GATEWAY, baseUrl + "/transactions/verify_by_reference?tx_ref=" + reference, secretKey, JsonNode.class).path("data");
        return statusOf(data);
    }

    /**
     * Charges a saved card with its Flutterwave token (tokenized charge): no customer interaction.
     * Anything not final is settled later through the webhook / verify call.
     */
    public GatewayChargeStatus chargeSavedCard(String token, String email, String country, BigDecimal amount,
                                               String currency, String reference) {
        log.info("Flutterwave: saved-card charge ref={} amount={} {}", reference, amount, currency);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("token", token);
        body.put("email", email);
        body.put("currency", currency);
        body.put("country", country);
        body.put("amount", amount);
        body.put("tx_ref", reference);
        body.put("narration", "ZentraPay wallet top-up");
        JsonNode reply = http.post(GATEWAY, baseUrl + "/tokenized-charges", secretKey, body, JsonNode.class);
        JsonNode data = reply == null ? null : reply.path("data");
        if (data == null || data.isMissingNode() || data.isNull()) {
            throw new PaymentGatewayException("Flutterwave declined the card charge: "
                    + (reply == null ? "no response" : reply.path("message").asString("no details")));
        }
        return statusOf(data);
    }

    private static GatewayChargeStatus statusOf(JsonNode data) {
        String status = data.path("status").asString("").toLowerCase();
        BigDecimal paid = data.path("amount").isNumber() ? data.path("amount").decimalValue() : null;
        return new GatewayChargeStatus("successful".equals(status), "failed".equals(status) || "cancelled".equals(status),
                paid, data.path("currency").asString(null), cardOf(data.path("card")));
    }

    private static GatewayCardToken cardOf(JsonNode card) {
        if (card == null || card.isMissingNode() || card.isNull()) {
            return null;
        }
        String token = card.path("token").asString("");
        String last4 = card.path("last_4digits").asString("");
        if (token.isBlank() || last4.isBlank()) {
            return null;
        }
        // expiry arrives as "MM/YY"
        Integer month = null;
        Integer year = null;
        String[] expiry = card.path("expiry").asString("").split("/");
        if (expiry.length == 2) {
            try {
                month = Integer.valueOf(expiry[0].trim());
                int y = Integer.parseInt(expiry[1].trim());
                year = y < 100 ? 2000 + y : y;
            } catch (NumberFormatException ignored) {
                // leave the expiry unknown
            }
        }
        String type = card.path("type").asString("").trim();
        String issuer = card.path("issuer").asString("").trim();
        String country = card.path("country").asString("").trim();
        return new GatewayCardToken("FLUTTERWAVE", token,
                last4 + "-" + card.path("first_6digits").asString("") + "-" + month + "-" + year,
                last4, type.isEmpty() ? null : type, type.isEmpty() ? null : type,
                issuer.isEmpty() ? null : issuer, month, year, country.isEmpty() ? null : country, true);
    }

    // ------------------------------------------------------------------
    // Bill payments (electricity, TV, airtime ...)
    // NOTE: paths follow the Flutterwave v3 Bills API; confirm them with one sandbox call before go-live.
    // ------------------------------------------------------------------

    /**
     * Checks that a meter / smartcard / phone number exists and returns the name on it.
     */
    public FlutterwaveValidateBillAccountResponseDTO validateBillAccount(String billerCode, String itemCode, String customer) {
        log.info("Flutterwave: validating bill customer for biller {}", billerCode);
        return http.get(GATEWAY,
                baseUrl + "/bills/" + itemCode + "/validate?code=" + billerCode + "&customer=" + customer,
                secretKey, FlutterwaveValidateBillAccountResponseDTO.class);
    }

    /**
     * Pays the bill from our Flutterwave balance. The reference is our idempotency key.
     */
    public FlutterwaveBillPaymentResponseDTO payBill(String billerCode, String itemCode, String country, String customer,
                                                     BigDecimal amount, String reference) {
        log.info("Flutterwave: paying bill ref={} biller={} amount={}", reference, billerCode, amount);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("country", country);
        body.put("customer_id", customer);
        body.put("amount", amount);
        body.put("recurrence", "ONCE");
        body.put("reference", reference);
        body.put("callback_url", webhookUrl);

        return http.post(GATEWAY, baseUrl + "/billers/" + billerCode + "/items/" + itemCode + "/payment",
                secretKey, body, FlutterwaveBillPaymentResponseDTO.class);

    }

    // ------------------------------------------------------------------
    // Account name lookup
    // ------------------------------------------------------------------

    /**
     * Returns the account holder's name for a bank account number.
     */
    public GatewayAccountResult resolveAccount(String accountNumber, String bankCode) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("account_number", accountNumber);
        body.put("account_bank", bankCode);

        FlutterwaveResolveResponseDTO response = http.post(GATEWAY, baseUrl + "/accounts/resolve", secretKey, body, FlutterwaveResolveResponseDTO.class);
        if (response == null || !"success".equalsIgnoreCase(response.status()) || response.data() == null || response.data().account_name() == null) {
            throw new PaymentGatewayException("Flutterwave could not resolve this account");
        }
        return new GatewayAccountResult(response.data().account_name(), response.data().account_number());
    }
}
