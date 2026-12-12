/// / Comment: Standardized Flutterwave v4 gateway client for ZentraPay using OAuth Bearer token and v4 payloads
//package com.zentrapay.backend.services.integration;
//
//import com.zentrapay.backend.dto.gateway.*;
//import com.zentrapay.backend.entity.GatewayCustomerModel;
//import com.zentrapay.backend.entity.GatewayRecipientsModel;
//import com.zentrapay.backend.exception.PaymentGatewayException;
//import com.zentrapay.backend.repository.GatewayCustomerRepository;
//import com.zentrapay.backend.repository.GatewayRecipientsRepository;
//import com.zentrapay.backend.services.common.Datatypes;
//import lombok.RequiredArgsConstructor;
//import lombok.extern.slf4j.Slf4j;
//import org.springframework.beans.factory.annotation.Value;
//import org.springframework.stereotype.Service;
//import org.springframework.transaction.annotation.Transactional;
//import tools.jackson.databind.JsonNode;
//
//import java.math.BigDecimal;
//import java.util.*;
//
///**
// * Flutterwave v4 gateway client (national and international failover).
// * Amounts are in major currency units (e.g., 10.50 GHS = 10.50).
// */
//@Slf4j
//@Service
//@RequiredArgsConstructor
//public class FlutterwaveServices {
//
//    private static final String GATEWAY = "Flutterwave";
//
//    private final GatewayHttp http;
//    private final GatewayCustomerRepository customers;
//    private final GatewayRecipientsRepository recipients;
//
//    // Replace with your OAuth 2.0 client_credentials token provider returning a valid v4 Bearer token
//    @Value("${flutterwave.base-url}")
//    String baseUrl;
//
//    @Value("${flutterwave.access-token:${flutterwave.secret-key}}")
//    String accessToken;
//
//    @Value("${flutterwave.redirect-url:}")
//    String redirectUrl;
//
//    @Value("${flutterwave.webhook-url:}")
//    String webhookUrl;
//
//    // ------------------------------------------------------------------
//    // Customers & Transfer Recipients (v4)
//    // ------------------------------------------------------------------
//
//    // Comment: Creates a Flutterwave v4 customer using nested name and phone objects
//    public String createCustomer(String email, String firstName, String lastName, String phoneNumber) {
//        if (email == null || email.isBlank()) {
//            throw new IllegalArgumentException("Customer email is required.");
//        }
//
//        Map<String, Object> nameObj = new LinkedHashMap<>();
//        nameObj.put("first", firstName != null ? firstName.trim() : "");
//        if (lastName != null && !lastName.isBlank()) {
//            nameObj.put("last", lastName.trim());
//        }
//
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("email", email.trim());
//        body.put("name", nameObj);
//
//        if (phoneNumber != null && !phoneNumber.isBlank()) {
//            String digitsOnly = phoneNumber.replaceAll("[^0-9]", "");
//            if (!digitsOnly.isEmpty()) {
//                Map<String, Object> phoneObj = new LinkedHashMap<>();
//                phoneObj.put("number", digitsOnly);
//                body.put("phone", phoneObj);
//            }
//        }
//
//        FlutterwaveCustomerResponseDTO response = http.post(
//                GATEWAY,
//                url("/customers"),
//                bearerToken(),
//                body,
//                FlutterwaveCustomerResponseDTO.class
//        );
//
//        if (response == null || !"success".equalsIgnoreCase(response.status())
//                || response.data() == null || response.data().id() == null) {
//            throw new PaymentGatewayException("Flutterwave v4 customer creation failed: "
//                    + (response == null ? "no response" : response.message()));
//        }
//
//        return String.valueOf(response.data().id());
//    }
//
//    // Comment: Creates a transfer recipient on Flutterwave v4 (/transfers/recipients)
//    public String createRecipient(
//            String railType,
//            String accountName,
//            String accountNumber,
//            String institutionCode,
//            String currency
//    ) {
//        String[] parts = (accountName == null ? "" : accountName.trim()).split("\\s+", 2);
//        String firstName = parts[0].isEmpty() ? "Recipient" : parts[0];
//        String lastName = parts.length > 1 && !parts[1].isBlank() ? parts[1].trim() : firstName;
//
//        Map<String, Object> nameObj = new LinkedHashMap<>();
//        nameObj.put("first", firstName);
//        nameObj.put("last", lastName);
//
//        Map<String, Object> bankObj = new LinkedHashMap<>();
//        bankObj.put("account_number", accountNumber);
//        bankObj.put("code", institutionCode);
//
//        String normalizedCurrency = currency == null ? "" : currency.trim().toUpperCase(Locale.ROOT);
//        String recipientType = (railType != null && !railType.isBlank())
//                ? railType.trim().toLowerCase(Locale.ROOT)
//                : ("bank_" + normalizedCurrency.toLowerCase(Locale.ROOT));
//
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("type", recipientType);
//        body.put("currency", normalizedCurrency);
//        body.put("name", nameObj);
//        body.put("bank", bankObj);
//
//        FlutterwaveRecipientResponseDTO response = http.post(
//                GATEWAY,
//                url("/transfers/recipients"),
//                bearerToken(),
//                body,
//                FlutterwaveRecipientResponseDTO.class
//        );
//
//        if (response == null || !"success".equalsIgnoreCase(response.status())
//                || response.data() == null || response.data().id() == null) {
//            throw new PaymentGatewayException("Flutterwave v4 recipient creation failed: "
//                    + (response == null ? "no response" : response.message()));
//        }
//
//        return String.valueOf(response.data().id());
//    }
//
//    // ------------------------------------------------------------------
//    // Transfers & Banks (v4)
//    // ------------------------------------------------------------------
//
//    // Comment: Initiates an instant bank transfer via Flutterwave v4 /direct-transfers
//    public FlutterwaveTransferResponseDTO transfer(BigDecimal amount, String currencyCode, String bankCode,
//                                                   String accountNumber, String accountName, String bankName,
//                                                   String reason, String reference) {
//        log.info("Flutterwave v4: transfer ref={} amount={} {}", reference, amount, currencyCode);
//        String normalizedCurrency = currencyCode == null ? "" : currencyCode.trim().toUpperCase(Locale.ROOT);
//
//        Map<String, Object> accountObj = new LinkedHashMap<>();
//        accountObj.put("account_number", accountNumber);
//        accountObj.put("code", bankCode);
//        if (bankName != null && !bankName.isBlank()) {
//            accountObj.put("name", bankName.trim());
//        }
//
//        Map<String, Object> recipientObj = new LinkedHashMap<>();
//        recipientObj.put("bank", accountObj);
//        if (accountName != null && !accountName.isBlank()) {
//            String[] parts = accountName.trim().split("\\s+", 2);
//            Map<String, Object> nameObj = new LinkedHashMap<>();
//            nameObj.put("first", parts[0]);
//            if (parts.length > 1) {
//                nameObj.put("last", parts[1]);
//            }
//            recipientObj.put("name", nameObj);
//        }
//
//        Map<String, Object> amountObj = new LinkedHashMap<>();
//        amountObj.put("value", amount);
//        amountObj.put("applies_to", "destination_currency");
//
//        Map<String, Object> currencyObj = new LinkedHashMap<>();
//        currencyObj.put("source_currency", normalizedCurrency);
//        currencyObj.put("destination_currency", normalizedCurrency);
//
//        Map<String, Object> instructionObj = new LinkedHashMap<>();
//        instructionObj.put("amount", amountObj);
//        instructionObj.put("currency", currencyObj);
//        instructionObj.put("recipient", recipientObj);
//
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("action", "instant");
//        body.put("reference", reference);
//        body.put("narration", (reason == null || reason.isBlank()) ? "Transfer" : reason.trim());
//        body.put("payment_instruction", instructionObj);
//
//        return http.post(GATEWAY, url("/direct-transfers"), bearerToken(), body, FlutterwaveTransferResponseDTO.class);
//    }
//
//    public String transferStatus(String reference) {
//        JsonNode response = http.get(GATEWAY, url("/transfers?reference=" + reference), bearerToken(), JsonNode.class);
//        JsonNode first = response == null ? null : response.path("data").path(0);
//        return (first == null || first.path("status").isMissingNode())
//                ? "UNKNOWN"
//                : first.path("status").asString().toUpperCase(Locale.ROOT);
//    }
//
//    // Comment: Resolves bank account details via Flutterwave v4 account lookup
//    public GatewayAccountResult resolveAccount(String accountNumber, String bankCode) {
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("account_number", accountNumber);
//        body.put("code", bankCode);
//
//        FlutterwaveResolveResponseDTO response = http.post(
//                GATEWAY,
//                url("/banks/account-lookup"),
//                bearerToken(),
//                body,
//                FlutterwaveResolveResponseDTO.class
//        );
//        if (response == null || !"success".equalsIgnoreCase(response.status())
//                || response.data() == null || response.data().account_name() == null) {
//            throw new PaymentGatewayException("Flutterwave v4 could not resolve this account");
//        }
//        return new GatewayAccountResult(response.data().account_name(), response.data().account_number());
//    }
//
//    // Comment: Fetches supported banks for a 2-letter ISO country code via Flutterwave v4 GET /banks?country=XX
//    public FlutterwaveBanksResponseDTO resolveBanksFor(String countryCode) {
//        if (countryCode == null || countryCode.isBlank()) {
//            throw new IllegalArgumentException("Country code is required.");
//        }
//        String normalizedCountry = countryCode.trim().toUpperCase(Locale.ROOT);
//        FlutterwaveBanksResponseDTO response = http.get(
//                GATEWAY,
//                url("/banks?country=" + normalizedCountry),
//                bearerToken(),
//                FlutterwaveBanksResponseDTO.class
//        );
//        if (response == null || !"success".equalsIgnoreCase(response.status()) || response.data() == null) {
//            throw new PaymentGatewayException("Flutterwave v4 could not fetch banks for country: " + normalizedCountry);
//        }
//        return response;
//    }
//
//    // ------------------------------------------------------------------
//    // Charges & Verification (v4)
//    // ------------------------------------------------------------------
//
//    public GatewayCheckoutResult initializeCheckout(String email, String fullName, String phoneNumber,
//                                                    BigDecimal amount, String currency, String reference) {
//        log.info("Flutterwave v4: charge/checkout ref={} amount={} {}", reference, amount, currency);
//        Map<String, Object> customer = new LinkedHashMap<>();
//        customer.put("email", email);
//        if (fullName != null && !fullName.isBlank()) {
//            String[] parts = fullName.trim().split("\\s+", 2);
//            Map<String, Object> nameObj = new LinkedHashMap<>();
//            nameObj.put("first", parts[0]);
//            if (parts.length > 1) {
//                nameObj.put("last", parts[1]);
//            }
//            customer.put("name", nameObj);
//        }
//        if (phoneNumber != null && !phoneNumber.isBlank()) {
//            Map<String, Object> phoneObj = new LinkedHashMap<>();
//            phoneObj.put("number", phoneNumber.replaceAll("[^0-9]", ""));
//            customer.put("phone", phoneObj);
//        }
//
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("reference", reference);
//        body.put("amount", amount);
//        body.put("currency", currency);
//        body.put("customer", customer);
//        if (redirectUrl != null && !redirectUrl.isBlank()) {
//            body.put("redirect_url", redirectUrl);
//        }
//
//        FlutterwavePaymentResponseDTO response = http.post(
//                GATEWAY,
//                url("/charges"),
//                bearerToken(),
//                body,
//                FlutterwavePaymentResponseDTO.class
//        );
//        if (response == null || !"success".equalsIgnoreCase(response.status()) || response.data() == null) {
//            throw new PaymentGatewayException("Flutterwave v4 charge rejected: "
//                    + (response == null ? "no response" : response.message()));
//        }
//        return new GatewayCheckoutResult(response.data().link(), null);
//    }
//
//    public GatewayChargeStatus chargeStatus(String reference) {
//        JsonNode reply = http.get(
//                GATEWAY,
//                url("/charges?reference=" + reference),
//                bearerToken(),
//                JsonNode.class
//        );
//        JsonNode data = reply == null ? null : reply.path("data");
//        if (data != null && data.isArray() && !data.isEmpty()) {
//            data = data.get(0);
//        }
//        if (data == null || data.isMissingNode() || data.isNull()) {
//            throw new PaymentGatewayException("Flutterwave v4 charge lookup returned no data for reference: " + reference);
//        }
//        return statusOf(data);
//    }
//
//    public GatewayChargeStatus chargeSavedCard(String token, String email, String country, BigDecimal amount,
//                                               String currency, String reference) {
//        log.info("Flutterwave v4: saved-card charge ref={} amount={} {}", reference, amount, currency);
//        Map<String, Object> paymentMethod = new LinkedHashMap<>();
//        paymentMethod.put("type", "card");
//        paymentMethod.put("token", token);
//
//        Map<String, Object> customer = new LinkedHashMap<>();
//        customer.put("email", email);
//
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("payment_method", paymentMethod);
//        body.put("customer", customer);
//        body.put("currency", currency);
//        body.put("amount", amount);
//        body.put("reference", reference);
//        body.put("narration", "ZentraPay wallet top-up");
//
//        JsonNode reply = http.post(GATEWAY, url("/charges"), bearerToken(), body, JsonNode.class);
//        JsonNode data = reply == null ? null : reply.path("data");
//        if (data == null || data.isMissingNode() || data.isNull()) {
//            throw new PaymentGatewayException("Flutterwave v4 declined the card charge: "
//                    + (reply == null ? "no response" : reply.path("message").asString("no details")));
//        }
//        return statusOf(data);
//    }
//
//    private static GatewayChargeStatus statusOf(JsonNode data) {
//        String status = data.path("status").asString("").toLowerCase(Locale.ROOT);
//        BigDecimal paid = data.path("amount").isNumber()
//                ? data.path("amount").decimalValue()
//                : (data.path("amount").path("value").isNumber() ? data.path("amount").path("value").decimalValue() : null);
//        return new GatewayChargeStatus(
//                "succeeded".equals(status) || "successful".equals(status),
//                "failed".equals(status) || "cancelled".equals(status) || "reversed".equals(status),
//                paid,
//                data.path("currency").asString(null),
//                cardOf(data.path("card"))
//        );
//    }
//
//    private static GatewayCardToken cardOf(JsonNode card) {
//        if (card == null || card.isMissingNode() || card.isNull()) {
//            return null;
//        }
//        String token = card.path("token").asString("");
//        String last4 = card.path("last_4digits").asString("");
//        if (token.isBlank() || last4.isBlank()) {
//            return null;
//        }
//        Integer month = null;
//        Integer year = null;
//        String[] expiry = card.path("expiry").asString("").split("/");
//        if (expiry.length == 2) {
//            try {
//                month = Integer.valueOf(expiry[0].trim());
//                int y = Integer.parseInt(expiry[1].trim());
//                year = y < 100 ? 2000 + y : y;
//            } catch (NumberFormatException ignored) {
//                // Leave expiry unknown if format is unexpected
//            }
//        }
//        String type = card.path("type").asString("").trim();
//        String issuer = card.path("issuer").asString("").trim();
//        String country = card.path("country").asString("").trim();
//        return new GatewayCardToken(
//                "FLUTTERWAVE",
//                token,
//                last4 + "-" + card.path("first_6digits").asString("") + "-" + month + "-" + year,
//                last4,
//                type.isEmpty() ? null : type,
//                type.isEmpty() ? null : type,
//                issuer.isEmpty() ? null : issuer,
//                month,
//                year,
//                country.isEmpty() ? null : country,
//                true
//        );
//    }
//
//    // ------------------------------------------------------------------
//    // Bill Payments (v4 Charges / Orders)
//    // ------------------------------------------------------------------
//
//    public FlutterwaveValidateBillAccountResponseDTO validateBillAccount(String billerCode, String itemCode, String customer) {
//        log.info("Flutterwave v4: validating bill customer for biller {}", billerCode);
//        return http.get(
//                GATEWAY,
//                url("/bills/" + itemCode + "/validate?code=" + billerCode + "&customer=" + customer),
//                bearerToken(),
//                FlutterwaveValidateBillAccountResponseDTO.class
//        );
//    }
//
//    public FlutterwaveBillPaymentResponseDTO payBill(String billerCode, String itemCode, String country, String customer,
//                                                     BigDecimal amount, String reference) {
//        log.info("Flutterwave v4: paying bill ref={} biller={} amount={}", reference, billerCode, amount);
//        Map<String, Object> body = new LinkedHashMap<>();
//        body.put("country", country);
//        body.put("customer_id", customer);
//        body.put("amount", amount);
//        body.put("recurrence", "ONCE");
//        body.put("reference", reference);
//        if (webhookUrl != null && !webhookUrl.isBlank()) {
//            body.put("callback_url", webhookUrl);
//        }
//
//        return http.post(
//                GATEWAY,
//                url("/billers/" + billerCode + "/items/" + itemCode + "/payment"),
//                bearerToken(),
//                body,
//                FlutterwaveBillPaymentResponseDTO.class
//        );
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
//        c.setGateway(Datatypes.Gateway.FLUTTERWAVE);
//        c.setGatewayCustomerCode(customerCode);
//        c.setEmail(email);
//        c.setPhoneNumber(phoneNumber);
//        return customers.save(c);
//    }
//
//    @Transactional
//    public GatewayRecipientsModel addRecipient(
//            String fwRecipientCode,
//            Datatypes.PayoutType payoutType,
//            String institutionName,
//            String institutionCode,
//            String railType,
//            String currencyCode,
//            String accountIdentifier,
//            String accountName
//    ) {
//        GatewayRecipientsModel r = new GatewayRecipientsModel();
//        r.setGateway(Datatypes.Gateway.FLUTTERWAVE);
//        r.setPayoutType(payoutType);
//        r.setInstitutionName(institutionName);
//        r.setInstitutionCode(institutionCode);
//        r.setRailType(railType);
//        r.setCurrency(currencyCode);
//        r.setAccountIdentifier(accountIdentifier);
//        r.setAccountName(accountName);
//        r.setGatewayRecipientCode(fwRecipientCode);
//        return recipients.save(r);
//    }
//
//    // Comment: Hook to swap in an OAuth 2.0 token service without changing call sites
//    private String bearerToken() {
//        return accessToken;
//    }
//
//    // Comment: Ensures clean single-slash joining regardless of trailing slash in flutterwave.base-url
//    private String url(String path) {
//        String normalizedBase = baseUrl.endsWith("/") ? baseUrl.substring(0, baseUrl.length() - 1) : baseUrl;
//        String normalizedPath = path.startsWith("/") ? path : "/" + path;
//        return normalizedBase + normalizedPath;
//    }
//}