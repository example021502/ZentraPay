/// / Comment: Standardized Paystack REST client for ZentraPay using normalized URLs and consistent exception handling
//package com.zentrapay.backend.services.integration;
//
//import com.zentrapay.backend.entity.GatewayCustomerModel;
//import com.zentrapay.backend.entity.GatewayRecipientsModel;
//import com.zentrapay.backend.exception.PaymentGatewayException;
//import com.zentrapay.backend.repository.GatewayCustomerRepository;
//import com.zentrapay.backend.repository.GatewayRecipientsRepository;
//import com.zentrapay.backend.services.common.Datatypes;
//import com.zentrapay.backend.services.common.Utils;
//import lombok.RequiredArgsConstructor;
//import lombok.extern.slf4j.Slf4j;
//import org.springframework.beans.factory.annotation.Value;
//import org.springframework.stereotype.Service;
//import org.springframework.transaction.annotation.Transactional;
//import tools.jackson.databind.JsonNode;
//
//import java.math.BigDecimal;
//import java.util.LinkedHashMap;
//import java.util.Locale;
//import java.util.Map;
//import java.util.Optional;
//import java.util.UUID;
//
///**
// * Paystack HTTP API client (https://api.paystack.co).
// * Orchestration and failover to Flutterwave happen in GatewayServices / TransactionService.
// */
//@Slf4j
//@Service
//@RequiredArgsConstructor
//public class PaystackServices {
//
//    private static final String GATEWAY = "Paystack";
//
//    private final GatewayHttp http;
//    private final GatewayCustomerRepository customers;
//    private final GatewayRecipientsRepository recipients;
//
//    @Value("${paystack.secret-key}")
//    String secretKey;
//
//    @Value("${paystack.base-url}")
//    String baseUrl;
//
//    @Value("${paystack.callback-url:}")
//    String callbackUrl;
//
//    // ------------------------------------------------------------------
//    // Customers & Recipients
//    // ------------------------------------------------------------------
//
//    // Comment: Creates a Paystack customer and returns customer_code (e.g., CUS_...)
//    public String createCustomer(String email, String firstName, String lastName, String phoneNumber) {
//        if (email == null || email.isBlank()) {
//            throw new IllegalArgumentException("Customer email is required.");
//        }
//
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("email", email.trim());
//        if (firstName != null && !firstName.isBlank()) {
//            body.put("first_name", firstName.trim());
//        }
//        if (lastName != null && !lastName.isBlank()) {
//            body.put("last_name", lastName.trim());
//        }
//        if (phoneNumber != null && !phoneNumber.isBlank()) {
//            body.put("phone", phoneNumber.trim());
//        }
//
//        return extractCustomerCode(
//                http.post(GATEWAY, url("/customer"), secretKey, body, PaystackResponseDTOs.PaystackCustomerResponseDTO.class)
//        );
//    }
//
//    public String fetchCustomer(String emailOrCode) {
//        return extractCustomerCode(
//                http.get(GATEWAY, url("/customer/" + emailOrCode), secretKey, PaystackResponseDTOs.PaystackCustomerResponseDTO.class)
//        );
//    }
//
//    private String extractCustomerCode(PaystackResponseDTOs.PaystackCustomerResponseDTO response) {
//        if (response == null || !Boolean.TRUE.equals(response.status())
//                || response.data() == null || response.data().customerCode() == null
//                || response.data().customerCode().isBlank()) {
//            throw new PaymentGatewayException("Paystack customer request failed: "
//                    + (response == null ? "no response" : response.message()));
//        }
//        return response.data().customerCode();
//    }
//
//    // Comment: Registers a transfer recipient on POST /transferrecipient and returns recipient_code (RCP_...)
//    public String createRecipient(
//            String railType,
//            String accountName,
//            String accountNumber,
//            String institutionCode,
//            String currency
//    ) {
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("type", railType);
//        body.put("name", accountName);
//        body.put("account_number", accountNumber);
//        body.put("bank_code", institutionCode);
//        if (currency != null && !currency.isBlank()) {
//            body.put("currency", currency.trim().toUpperCase(Locale.ROOT));
//        }
//
//        PaystackResponseDTOs.PaystackRecipientResponseDTO response = http.post(
//                GATEWAY,
//                url("/transferrecipient"),
//                secretKey,
//                body,
//                PaystackResponseDTOs.PaystackRecipientResponseDTO.class
//        );
//        if (response == null || !Boolean.TRUE.equals(response.status())
//                || response.data() == null || response.data().recipientCode() == null
//                || response.data().recipientCode().isBlank()) {
//            throw new PaymentGatewayException("Paystack recipient request failed: "
//                    + (response == null ? "no response" : response.message()));
//        }
//        return response.data().recipientCode();
//    }
//
//    // ------------------------------------------------------------------
//    // Transfers & Bank Lookup
//    // ------------------------------------------------------------------
//
//    // Comment: Initiates a single transfer via POST /transfer using minor currency units
//    public PaystackResponseDTOs.PaystackTransferResponseDTO transfer(BigDecimal amount, String currencyCode, String recipientCode,
//                                                                     String reason, String reference) {
//        log.info("Paystack: transfer ref={} amount={} {}", reference, amount, currencyCode);
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("source", "balance");
//        body.put("amount", Utils.money(amount));
//        body.put("recipient", recipientCode);
//        body.put("reason", (reason == null || reason.isBlank()) ? "Transfer" : reason.trim());
//        body.put("reference", reference);
//        if (currencyCode != null && !currencyCode.isBlank()) {
//            body.put("currency", currencyCode.trim().toUpperCase(Locale.ROOT));
//        }
//        return http.post(GATEWAY, url("/transfer"), secretKey, body, PaystackResponseDTOs.PaystackTransferResponseDTO.class);
//    }
//
//    public String transferStatus(String reference) {
//        PaystackResponseDTOs.PaystackTransferResponseDTO response = http.get(
//                GATEWAY,
//                url("/transfer/verify/" + reference),
//                secretKey,
//                PaystackResponseDTOs.PaystackTransferResponseDTO.class
//        );
//        if (response == null || response.data() == null || response.data().status() == null) {
//            return "UNKNOWN";
//        }
//        return response.data().status().trim().toUpperCase(Locale.ROOT);
//    }
//
//    // Comment: Resolves account holder name via GET /bank/resolve
//    public GatewayAccountResult resolveAccount(String accountNumber, String bankCode) {
//        PaystackResponseDTOs.PaystackAccountResolveResponseDTO response = http.get(
//                GATEWAY,
//                url("/bank/resolve?account_number=" + accountNumber + "&bank_code=" + bankCode),
//                secretKey,
//                PaystackResponseDTOs.PaystackAccountResolveResponseDTO.class
//        );
//        if (response == null || !Boolean.TRUE.equals(response.status())
//                || response.data() == null || response.data().accountName() == null) {
//            throw new PaymentGatewayException("Paystack could not resolve this account");
//        }
//        return new GatewayAccountResult(response.data().accountName(), response.data().accountNumber());
//    }
//
//    // Comment: Lists banks/operators for a lowercase country name via GET /bank
//    public PaystackResponseDTOs.PaystackBanksResponseDTO resolveBanksFor(String countryName) {
//        if (countryName == null || countryName.isBlank()) {
//            throw new IllegalArgumentException("Country name is required for Paystack bank lookup.");
//        }
//        String normalizedCountry = countryName.trim().toLowerCase(Locale.ROOT);
//        PaystackResponseDTOs.PaystackBanksResponseDTO response = http.get(
//                GATEWAY,
//                url("/bank?country=" + normalizedCountry + "&perPage=50"),
//                secretKey,
//                PaystackResponseDTOs.PaystackBanksResponseDTO.class
//        );
//        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null) {
//            throw new PaymentGatewayException("Paystack could not fetch banks for country: " + normalizedCountry);
//        }
//        return response;
//    }
//
//    // Comment: Executes a bank payout for a resolved GatewayRecipientsModel using POST /transfer
//    public PaystackResponseDTOs.PaystackTransferResponseDTO toBank(
//            GatewayCustomerModel customer,
//            GatewayRecipientsModel recipient,
//            BigDecimal amount,
//            String currencyCode,
//            String reason,
//            String reference
//    ) {
//        if (recipient == null || recipient.getGatewayRecipientCode() == null
//                || recipient.getGatewayRecipientCode().isBlank()) {
//            throw new IllegalArgumentException("Paystack recipient code is required for transfer.");
//        }
//        PaystackResponseDTOs.PaystackTransferResponseDTO response = transfer(
//                amount,
//                currencyCode,
//                recipient.getGatewayRecipientCode(),
//                reason,
//                reference
//        );
//        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null) {
//            throw new PaymentGatewayException("Paystack transfer failed: "
//                    + (response == null ? "no response" : response.message()));
//        }
//        return response;
//    }
//
//    // ------------------------------------------------------------------
//    // Checkout & Card Charges (Wallet Funding)
//    // ------------------------------------------------------------------
//
//    public GatewayCheckoutResult initializeCheckout(String email, BigDecimal amount, String currency, String reference) {
//        log.info("Paystack: checkout ref={} amount={} {}", reference, amount, currency);
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("email", email);
//        body.put("amount", Utils.money(amount));
//        body.put("currency", currency);
//        body.put("reference", reference);
//        if (callbackUrl != null && !callbackUrl.isBlank()) {
//            body.put("callback_url", callbackUrl);
//        }
//
//        PaystackResponseDTOs.PaystackInitializeResponseDTO response = http.post(
//                GATEWAY,
//                url("/transaction/initialize"),
//                secretKey,
//                body,
//                PaystackResponseDTOs.PaystackInitializeResponseDTO.class
//        );
//        if (response == null || !Boolean.TRUE.equals(response.status()) || response.data() == null) {
//            throw new PaymentGatewayException("Paystack checkout rejected: "
//                    + (response == null ? "no response" : response.message()));
//        }
//        return new GatewayCheckoutResult(response.data().authorizationUrl(), response.data().accessCode());
//    }
//
//    public GatewayChargeStatus chargeStatus(String reference) {
//        JsonNode body = http.get(GATEWAY, url("/transaction/verify/" + reference), secretKey, JsonNode.class);
//        JsonNode data = body == null ? null : body.path("data");
//        if (data == null || data.isMissingNode() || data.isNull()) {
//            return new GatewayChargeStatus(false, false, null, null);
//        }
//        return statusOf(data);
//    }
//
//    public GatewayChargeStatus chargeSavedCard(String authorizationCode, String email, BigDecimal amount,
//                                               String currency, String reference) {
//        log.info("Paystack: saved-card charge ref={} amount={} {}", reference, amount, currency);
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("authorization_code", authorizationCode);
//        body.put("email", email);
//        body.put("amount", Utils.money(amount));
//        body.put("currency", currency);
//        body.put("reference", reference);
//
//        JsonNode reply = http.post(
//                GATEWAY,
//                url("/transaction/charge_authorization"),
//                secretKey,
//                body,
//                JsonNode.class
//        );
//        JsonNode data = reply == null ? null : reply.path("data");
//        if (data == null || data.isMissingNode() || data.isNull()) {
//            throw new PaymentGatewayException("Paystack declined the card charge: "
//                    + (reply == null ? "no response" : reply.path("message").asString("no details")));
//        }
//        return statusOf(data);
//    }
//
//    private static GatewayChargeStatus statusOf(JsonNode data) {
//        String status = data.path("status").asString("").toLowerCase(Locale.ROOT);
//        BigDecimal paid = data.path("amount").isNumber() ? data.path("amount").decimalValue().movePointLeft(2) : null;
//        return new GatewayChargeStatus(
//                "success".equals(status),
//                "failed".equals(status) || "reversed".equals(status),
//                paid,
//                data.path("currency").asString(null),
//                cardOf(data.path("authorization"))
//        );
//    }
//
//    private static GatewayCardToken cardOf(JsonNode auth) {
//        if (auth == null || auth.isMissingNode() || auth.isNull()) {
//            return null;
//        }
//        String token = auth.path("authorization_code").asString("");
//        String last4 = auth.path("last4").asString("");
//        if (token.isBlank() || last4.isBlank() || !"card".equalsIgnoreCase(auth.path("channel").asString("card"))) {
//            return null;
//        }
//        Integer month = parseInt(auth.path("exp_month").asString(""));
//        Integer year = parseInt(auth.path("exp_year").asString(""));
//        String signature = auth.path("signature").asString("");
//        if (signature.isBlank()) {
//            signature = last4 + "-" + month + "-" + year;
//        }
//        return new GatewayCardToken(
//                "PAYSTACK",
//                token,
//                signature,
//                last4,
//                trimToNull(auth.path("brand").asString("")),
//                trimToNull(auth.path("card_type").asString("")),
//                trimToNull(auth.path("bank").asString("")),
//                month,
//                year,
//                trimToNull(auth.path("country_code").asString("")),
//                auth.path("reusable").asBoolean(false)
//        );
//    }
//
//    private static Integer parseInt(String s) {
//        try {
//            return s == null || s.isBlank() ? null : Integer.valueOf(s.trim());
//        } catch (NumberFormatException e) {
//            return null;
//        }
//    }
//
//    private static String trimToNull(String s) {
//        return s == null || s.isBlank() ? null : s.trim();
//    }
//
//    // ------------------------------------------------------------------
//    // Local Persistence Helpers (Customers & Recipients)
//    // ------------------------------------------------------------------
//
//    @Transactional(readOnly = true)
//    public Optional<GatewayCustomerModel> customerFor(
//            UUID userId,
//            String email,
//            Datatypes.Gateway gateway
//    ) {
//        return customers.getCustomerByUserIdAndEmailIgnoreCaseAndGateway(userId, email, gateway);
//    }
//
//    @Transactional(readOnly = true)
//    public Optional<GatewayRecipientsModel> recipientFor(
//            Datatypes.PayoutType payoutType,
//            String institutionName,
//            String accountIdentifier,
//            String accountName,
//            String currencyCode
//    ) {
//        return recipients.getRecipientByPayoutTypeAndInstitutionNameIgnoreCaseAndAccountIdentifierIgnoreCaseAndAccountNameIgnoreCaseAndCurrencyCodeIgnoreCase(
//                payoutType,
//                institutionName,
//                accountIdentifier,
//                accountName,
//                currencyCode
//        );
//    }
//
//    @Transactional
//    public GatewayCustomerModel addCustomer(
//            String customerCode,
//            UUID userId,
//            String firstName,
//            String lastName,
//            String email,
//            String phoneNumber
//    ) {
//        GatewayCustomerModel c = new GatewayCustomerModel();
//        c.setUserId(userId);
//        c.setName(((firstName != null ? firstName : "") + " " + (lastName != null ? lastName : "")).trim());
//        c.setGateway(Datatypes.Gateway.PAYSTACK);
//        c.setGatewayCustomerCode(customerCode);
//        c.setEmail(email);
//        c.setPhoneNumber(phoneNumber);
//        return customers.save(c);
//    }
//
//    @Transactional
//    public GatewayRecipientsModel addRecipient(
//            String recipientCode,
//            Datatypes.PayoutType payoutType,
//            String institutionName,
//            String institutionCode,
//            String railType,
//            String currencyCode,
//            String accountIdentifier,
//            String accountName
//    ) {
//        GatewayRecipientsModel r = new GatewayRecipientsModel();
//        r.setGateway(Datatypes.Gateway.PAYSTACK);
//        r.setPayoutType(payoutType);
//        r.setInstitutionName(institutionName);
//        r.setInstitutionCode(institutionCode);
//        r.setRailType(railType);
//        r.setCurrency(currencyCode);
//        r.setAccountIdentifier(accountIdentifier);
//        r.setAccountName(accountName);
//        r.setGatewayRecipientCode(recipientCode);
//        return recipients.save(r);
//    }
//
//    // Comment: Ensures clean single-slash joining regardless of trailing slash in paystack.base-url
//    private String url(String path) {
//        String normalizedBase = baseUrl.endsWith("/") ? baseUrl.substring(0, baseUrl.length() - 1) : baseUrl;
//        String normalizedPath = path.startsWith("/") ? path : "/" + path;
//        return normalizedBase + normalizedPath;
//    }
//}