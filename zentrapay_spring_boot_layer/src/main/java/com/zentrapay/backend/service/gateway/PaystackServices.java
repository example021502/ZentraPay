package com.zentrapay.backend.service.gateway;

import com.zentrapay.backend.dto.gateway.*;
import com.zentrapay.backend.exception.PaymentGatewayException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import tools.jackson.databind.JsonNode;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * The Paystack HTTP API. This class only talks to Paystack; deciding when to use it and when to fail over
 * to Flutterwave happens in the payment services. Every failure is a PaymentGatewayException.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PaystackServices {

    private static final String GATEWAY = "Paystack";

    private final GatewayHttp http;

    @Value("${paystack.secret-key}")
    private String secretKey;

    @Value("${paystack.base-url}")
    private String baseUrl;

    @Value("${paystack.callback-url:}")
    private String callbackUrl;

    // Returns Paystack's customer code
    public String createCustomer(String email, String firstName, String lastName, String phoneNumber) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("email", email);
        body.put("first_name", firstName);
        body.put("last_name", lastName);
        if (phoneNumber != null && !phoneNumber.isBlank()) {
            body.put("phone", phoneNumber);
        }
        return customerCode(http.post(GATEWAY, baseUrl + "/customer", secretKey, body, PaystackCustomerResponseDTO.class));
    }

    public String fetchCustomer(String email) {
        return customerCode(http.get(GATEWAY, baseUrl + "/customer/" + email, secretKey, PaystackCustomerResponseDTO.class));
    }

    private String customerCode(PaystackCustomerResponseDTO response) {
        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null
                || response.data().customerCode() == null) {
            throw new PaymentGatewayException("Paystack customer request failed: "
                    + (response == null ? "no response" : response.message()));
        }
        return response.data().customerCode();
    }

    // Returns the recipient code that transfers are addressed to
    public String createRecipient(String railType, String accountName, String accountNumber,
                                  String institutionCode, String currency) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("type", railType);
        body.put("name", accountName);
        body.put("account_number", accountNumber);
        body.put("bank_code", institutionCode);
        body.put("currency", currency);
        PaystackRecipientResponseDTO response =
                http.post(GATEWAY, baseUrl + "/transferrecipient", secretKey, body, PaystackRecipientResponseDTO.class);
        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null
                || response.data().recipientCode() == null) {
            throw new PaymentGatewayException("Paystack recipient request failed: "
                    + (response == null ? "no response" : response.message()));
        }
        return response.data().recipientCode();
    }

    public PaystackTransferResponseDTO transfer(BigDecimal amount, String currencyCode, String recipientCode,
                                                String reason, String reference) {
        log.info("Paystack: transfer ref={} amount={} {}", reference, amount, currencyCode);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("source", "balance");
        body.put("amount", toMinorUnits(amount));
        body.put("recipient", recipientCode);
        body.put("reason", (reason == null || reason.isBlank()) ? "Transfer" : reason);
        body.put("reference", reference);
        body.put("currency", currencyCode);
        return http.post(GATEWAY, baseUrl + "/transfer", secretKey, body, PaystackTransferResponseDTO.class);
    }

    public String transferStatus(String reference) {
        PaystackTransferResponseDTO response = http.get(GATEWAY, baseUrl + "/transfer/verify/" + reference, secretKey, PaystackTransferResponseDTO.class);
        return response == null || response.data() == null ? "unknown" : String.valueOf(response.data().status()).toLowerCase();
    }

    // ------------------------------------------------------------------
    // Checkout (wallet funding)
    // ------------------------------------------------------------------

    /**
     * Starts a hosted checkout the user pays on. Returns the pay-page url and the SDK access code.
     */
    public GatewayCheckoutResult initializeCheckout(String email, BigDecimal amount, String currency, String reference) {
        log.info("Paystack: checkout ref={} amount={} {}", reference, amount, currency);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("email", email);
        body.put("amount", toMinorUnits(amount));
        body.put("currency", currency);
        body.put("reference", reference);
        if (callbackUrl != null && !callbackUrl.isBlank()) {
            body.put("callback_url", callbackUrl);
        }

        PaystackInitializeResponseDTO response = http.post(GATEWAY, baseUrl + "/transaction/initialize", secretKey, body, PaystackInitializeResponseDTO.class);
        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null) {
            throw new PaymentGatewayException("Paystack checkout rejected: " + (response == null ? "no response" : response.message()));
        }
        return new GatewayCheckoutResult(response.data().authorizationUrl(), response.data().accessCode());
    }

    /**
     * Asks Paystack what happened to a checkout (used when the webhook never arrived). When the customer
     * paid with a card Paystack can charge again, the reply also carries that card's token.
     */
    public GatewayChargeStatus chargeStatus(String reference) {
        JsonNode body = http.get(GATEWAY, baseUrl + "/transaction/verify/" + reference, secretKey, JsonNode.class);
        JsonNode data = body == null ? null : body.path("data");
        if (data == null || data.isMissingNode() || data.isNull()) {
            return new GatewayChargeStatus(false, false, null, null);
        }
        return statusOf(data);
    }

    /**
     * Charges a saved card (Paystack "charge authorization"): no customer interaction, so it works only for
     * cards the customer already approved and Paystack marked reusable. Returns what Paystack says right away;
     * anything not final is settled later through the webhook / verify call.
     */
    public GatewayChargeStatus chargeSavedCard(String authorizationCode, String email, BigDecimal amount,
                                               String currency, String reference) {
        log.info("Paystack: saved-card charge ref={} amount={} {}", reference, amount, currency);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("authorization_code", authorizationCode);
        body.put("email", email);
        body.put("amount", toMinorUnits(amount));
        body.put("currency", currency);
        body.put("reference", reference);
        JsonNode reply = http.post(GATEWAY, baseUrl + "/transaction/charge_authorization", secretKey, body, JsonNode.class);
        JsonNode data = reply == null ? null : reply.path("data");
        if (data == null || data.isMissingNode() || data.isNull()) {
            throw new PaymentGatewayException("Paystack declined the card charge: "
                    + (reply == null ? "no response" : reply.path("message").asString("no details")));
        }
        return statusOf(data);
    }

    // Shared by verify and charge-authorization replies (same "data" shape)
    private static GatewayChargeStatus statusOf(JsonNode data) {
        String status = data.path("status").asString("").toLowerCase();
        BigDecimal paid = data.path("amount").isNumber() ? data.path("amount").decimalValue().movePointLeft(2) : null;
        return new GatewayChargeStatus("success".equals(status),
                "failed".equals(status) || "reversed".equals(status),
                paid, data.path("currency").asString(null), cardOf(data.path("authorization")));
    }

    private static GatewayCardToken cardOf(JsonNode auth) {
        if (auth == null || auth.isMissingNode() || auth.isNull()) {
            return null;
        }
        String token = auth.path("authorization_code").asString("");
        String last4 = auth.path("last4").asString("");
        if (token.isBlank() || last4.isBlank() || !"card".equalsIgnoreCase(auth.path("channel").asString("card"))) {
            return null;
        }
        Integer month = parseInt(auth.path("exp_month").asString(""));
        Integer year = parseInt(auth.path("exp_year").asString(""));
        String signature = auth.path("signature").asString("");
        if (signature.isBlank()) {
            signature = last4 + "-" + month + "-" + year;
        }
        return new GatewayCardToken("PAYSTACK", token, signature, last4,
                trimToNull(auth.path("brand").asString("")), trimToNull(auth.path("card_type").asString("")),
                trimToNull(auth.path("bank").asString("")), month, year,
                trimToNull(auth.path("country_code").asString("")), auth.path("reusable").asBoolean(false));
    }

    private static Integer parseInt(String s) {
        try {
            return s == null || s.isBlank() ? null : Integer.valueOf(s.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private static String trimToNull(String s) {
        return s == null || s.isBlank() ? null : s.trim();
    }

    // ------------------------------------------------------------------
    // Account name lookup
    // ------------------------------------------------------------------

    /**
     * Returns the account holder's name for a bank account number.
     */
    public GatewayAccountResult resolveAccount(String accountNumber, String bankCode) {
        PaystackAccountResolveResponseDTO response = http.get(GATEWAY,
                baseUrl + "/bank/resolve?account_number=" + accountNumber + "&bank_code=" + bankCode,
                secretKey, PaystackAccountResolveResponseDTO.class);
        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null || response.data().accountName() == null) {
            throw new PaymentGatewayException("Paystack could not resolve this account");
        }
        return new GatewayAccountResult(response.data().accountName(), response.data().accountNumber());
    }

    // Paystack amounts are whole minor units: 10.50 GHS -> 1050
    static long toMinorUnits(BigDecimal amount) {
        // Round first: a converted amount can carry many decimals and longValueExact would throw on them
        return amount.setScale(2, java.math.RoundingMode.HALF_UP).movePointRight(2).longValueExact();
    }
}
