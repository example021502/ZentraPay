package com.zentrapay.backend;

import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.services.gateway.GatewayHttp;
import com.zentrapay.backend.services.LedgerOperations;
import com.zentrapay.backend.services.ImageHostingService;
import com.zentrapay.backend.services.mail.MailService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.invocation.InvocationOnMock;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.ThreadLocalRandom;
import java.util.function.Supplier;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doAnswer;
import static org.mockito.Mockito.when;

/**
 * The platform's main journeys, run through the real HTTP API against a real (empty) PostgreSQL database.
 * Only the outside world is faked: Paystack, Flutterwave, Onafriq and the KYC image host. No money moves.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = {
        "onafriq.secret-key=test-onafriq-key",
        "onafriq.partner-id=test-partner",
        // The receive limit is one number for every currency, so 50 (right for GHS) would refuse any KES amount
        "zentrapay.limits.receive.tier1=5000"
})
class PlatformFlowTest {

    private static final String PASSWORD = "Sup3r-secret!";
    private static final String PIN = "4821";

    @MockitoBean
    private GatewayHttp gatewayHttp;
    @MockitoBean
    private ImageHostingService imageHost;
    @MockitoBean
    private MailService mail;

    @Autowired
    private JdbcTemplate db;

    @Value("${local.server.port}")
    private int port;
    @Value("${paystack.secret-key}")
    private String paystackSecret;

    private final JsonMapper json = JsonMapper.builder().build();
    private final HttpClient client = HttpClient.newHttpClient();

    /**
     * "Paystack /transfer" -> the reply to give. Anything not listed is refused, like a real 4xx.
     */
    private final Map<String, Supplier<String>> gatewayReplies = new ConcurrentHashMap<>();
    private final List<String> gatewayCalls = new CopyOnWriteArrayList<>();

    private record User(UUID id, String token, String email, String phone, String country) {
    }

    private record Reply(int status, JsonNode body) {
        JsonNode data() {
            return body.path("data");
        }

        String message() {
            return body.path("message").asString("");
        }
    }

    @BeforeEach
    void fakeTheOutsideWorld() {
        gatewayReplies.clear();
        gatewayCalls.clear();
        // post(gateway, url, key, body, type) / get(gateway, url, key, type)
        doAnswer(call -> answer(call, call.getArgument(4))).when(gatewayHttp).post(any(), any(), any(), any(), any());
        doAnswer(call -> answer(call, call.getArgument(3))).when(gatewayHttp).get(any(), any(), any(), any());
        when(mail.isConfigured()).thenReturn(true);
        when(mail.send(any(), any(), any())).thenReturn(true);
        when(imageHost.upload(any(), any(), any())).thenAnswer(call ->
                new ImageHostingService.HostedImage("https://images.test/" + call.getArgument(1) + ".png", null));
    }

    private Object answer(InvocationOnMock call, Class<?> type) {
        String gateway = call.getArgument(0);
        String path = ((String) call.getArgument(1)).split("\\?")[0];
        for (Map.Entry<String, Supplier<String>> reply : gatewayReplies.entrySet()) {
            String[] key = reply.getKey().split(" ", 2);
            if (key[0].equals(gateway) && path.endsWith(key[1])) {
                gatewayCalls.add(reply.getKey());
                return json.readValue(reply.getValue().get(), type);
            }
        }
        gatewayCalls.add(gateway + " (refused) " + path);
        throw new PaymentGatewayException(gateway + " rejected the request: not available in this test");
    }

    private void gatewaySays(String key, String reply) {
        gatewayReplies.put(key, () -> reply);
    }

    private void gatewayFails(String key, boolean outcomeUnknown) {
        gatewayReplies.put(key, () -> {
            if (outcomeUnknown) {
                throw PaymentGatewayException.unknownOutcome("no answer in time", null);
            }
            throw new PaymentGatewayException("refused");
        });
    }

    private boolean called(String gateway) {
        return gatewayCalls.stream().anyMatch(c -> c.startsWith(gateway + " "));
    }

    // ================================================================== account and KYC

    @Test
    void aNewUserHasAnAccountInTheirNationalCurrencyAndCanSignIn() {
        User ama = register("Ama", "GH");

        Reply me = get("/api/users/me", ama.token());
        assertEquals(200, me.status(), me.message());
        assertEquals(ama.email(), me.data().path("user").path("email").asString());
        assertEquals(1, me.data().path("user").path("kycTier").asInt());
        assertFalse(me.body().toString().toLowerCase().contains("hash"), "no password or PIN hash may leave the server");

        Reply accounts = get("/api/accounts/balances", ama.token());
        assertEquals("GHS", accounts.data().path("fiatBalances").path(0).path("currency").asString());
        assertTrue(accounts.data().path("fiatBalances").path(0).path("isDefault").asBoolean());
        assertMoney("0", balance(ama, "GHS"));

        Reply login = post("/api/users/login", null, Map.of("email", ama.email(), "password", PASSWORD));
        assertEquals(200, login.status(), login.message());
        assertEquals(400, post("/api/users/login", null,
                Map.of("email", ama.email(), "password", "wrong-password")).status());
        assertTrue(get("/api/users/me", null).status() >= 401);
    }

    @Test
    void kycDocumentsAreUploadedReviewedAndSentBackForReviewWhenChanged() {
        User ama = register("Ama", "GH");
        Map<String, Object> details = new LinkedHashMap<>();
        details.put("dateOfBirth", "1994-03-12");
        details.put("nationalityCountryCode", "GH");
        details.put("documentType", "national_id");
        details.put("documentNumber", "GHA-123456789-0");
        details.put("documentIssuingCountryCode", "GH");
        details.put("documentExpirationDate", "2031-01-01");
        details.put("addressLine1", "12 Ring Road");
        details.put("cityName", "Accra");
        details.put("occupationTitle", "Trader");

        Reply saved = send("PUT", "/api/users/me/profile", ama.token(), details);
        assertEquals(200, saved.status(), saved.message());
        assertTrue(saved.data().toString().contains("GHA-123456789-0"), saved.data().toString());

        for (String type : List.of("id-front", "id-back", "selfie")) {
            Reply upload = upload(ama, type);
            assertEquals(200, upload.status(), upload.message());
        }
        assertEquals(200, get("/api/users/me/documents/selfie", ama.token()).status());
        assertKycStatus(ama, "SUBMITTED");
        assertEquals(1, tier(ama), "uploading never raises the tier");

        // An ordinary user cannot review anyone
        assertEquals(404, post("/api/kyc/review/" + ama.id() + "/approve", ama.token(), Map.of()).status());

        User officer = officer();
        Reply queue = get("/api/kyc/review/queuedDocuments", officer.token());
        assertEquals(200, queue.status(), queue.message());
        assertTrue(queue.data().toString().contains(ama.id().toString()));
        Reply view = get("/api/kyc/review/" + ama.id(), officer.token());
        assertEquals(200, view.status(), view.message());
        assertFalse(view.body().toString().contains("passwordHash"));

        Reply approved = post("/api/kyc/review/" + ama.id() + "/approve", officer.token(), Map.of("note", "ok"));
        assertEquals(200, approved.status(), approved.message());
        assertKycStatus(ama, "VERIFIED");
        assertEquals(2, tier(ama));

        // Changing the ID puts the documents back in the queue
        Reply changed = send("PATCH", "/api/users/me", ama.token(), Map.of("documentNumber", "GHA-999999999-9"));
        assertEquals(200, changed.status(), changed.message());
        assertKycStatus(ama, "SUBMITTED");

        Reply rejected = post("/api/kyc/review/" + ama.id() + "/reject", officer.token(), Map.of("note", "Blurry photo"));
        assertEquals(200, rejected.status(), rejected.message());
        assertKycStatus(ama, "REJECTED");
        assertEquals(1, tier(ama));
        assertEquals(200, upload(ama, "id-front").status());
        assertKycStatus(ama, "SUBMITTED");
    }

    // ================================================================== funding

    @Test
    void paystackFundsTheAccountOnceEvenWhenTheWebhookRepeats() {
        User ama = register("Ama", "GH");
        gatewaySays("Paystack /transaction/initialize", """
                {"status":true,"data":{"authorization_url":"https://pay.test/x","access_code":"abc"}}""");

        Reply checkout = post("/api/topup/checkout", ama.token(), Map.of("amount", 80, "currencyCode", "GHS"));
        assertEquals(200, checkout.status(), checkout.message());
        assertFalse(called("Flutterwave"), "Flutterwave is only the failover");
        assertMoney("0", balance(ama, "GHS"));

        String reference = reference(checkout);
        paystackWebhook("charge.success", reference, 8000, "GHS");
        paystackWebhook("charge.success", reference, 8000, "GHS");
        assertMoney("80", balance(ama, "GHS"));
    }

    @Test
    void flutterwaveTakesOverTheTopUpWhenPaystackFails() {
        User ama = register("Ama", "GH");
        gatewayFails("Paystack /transaction/initialize", false);
        gatewaySays("Flutterwave /payments", """
                {"status":"success","data":{"link":"https://pay.test/fw"}}""");

        Reply checkout = post("/api/topup/checkout", ama.token(), Map.of("amount", 30, "currencyCode", "GHS"));
        assertEquals(200, checkout.status(), checkout.message());
        assertTrue(called("Paystack"));
        assertTrue(called("Flutterwave"));

        gatewaySays("Flutterwave /transactions/verify_by_reference", """
                {"status":"success","data":{"status":"successful","amount":30,"currency":"GHS"}}""");
        Reply verified = get("/api/topup/verify/" + reference(checkout), ama.token());
        assertEquals("SUCCESS", verified.data().path("status").asString(), verified.message());
        assertMoney("30", balance(ama, "GHS"));
    }

    // ================================================================== sending and receiving

    @Test
    void moneyMovesBetweenUsersOfTheSameCountryInOneCurrency() {
        User ama = register("Ama", "GH");
        User kofi = register("Kofi", "GH");
        fund(ama, 50);

        Map<String, Object> payment = walletPayment(kofi, "GHS", 10, "key-1", PIN);
        Reply sent = post("/api/payments/pay", ama.token(), payment);
        assertEquals(200, sent.status(), sent.message());
        assertEquals("SUCCESS", sent.data().path("status").asString().toUpperCase());
        assertMoney("40", balance(ama, "GHS"));
        assertMoney("10", balance(kofi, "GHS"));

        // The same request again is answered with the same payment: nothing moves twice
        Reply replay = post("/api/payments/pay", ama.token(), payment);
        assertEquals(sent.data().path("transactionId").asString(), replay.data().path("transactionId").asString());
        assertMoney("40", balance(ama, "GHS"));

        assertEquals(400, post("/api/payments/pay", ama.token(),
                walletPayment(kofi, "GHS", 10, "key-2", "0000")).status());
        Reply overLimit = post("/api/payments/pay", ama.token(), walletPayment(kofi, "GHS", 25, "key-3", PIN));
        assertTrue(overLimit.message().contains("Limit exceeded"), overLimit.message());
        assertMoney("40", balance(ama, "GHS"));
        assertTrue(get("/api/history", ama.token()).status() < 500);
    }

    @Test
    void anotherCurrencyMustBeConvertedFirstAndAnotherCountryMustUseRemittance() {
        User ama = register("Ama", "GH");
        User kofi = register("Kofi", "GH");
        User wanjiru = register("Wanjiru", "KE");
        fund(ama, 50);
        createAccount(ama, "USD");

        Reply wrongCurrency = post("/api/payments/pay", ama.token(), walletPayment(kofi, "USD", 1, "k1", PIN));
        assertEquals(400, wrongCurrency.status());
        assertTrue(wrongCurrency.message().toLowerCase().contains("convert"), wrongCurrency.message());

        Reply abroad = post("/api/payments/pay", ama.token(), walletPayment(wanjiru, "GHS", 5, "k2", PIN));
        assertEquals(400, abroad.status());
        assertTrue(abroad.message().contains("ZRemit"), abroad.message());
        assertMoney("50", balance(ama, "GHS"));
    }

    @Test
    void theConverterShowsTheRateAndThenMovesTheMoneyBetweenTheUsersAccounts() {
        User ama = register("Ama", "GH");
        fund(ama, 152);
        createAccount(ama, "USD");

        Reply quote = get("/api/converter/quote?from=GHS&to=USD&amount=76", ama.token());
        assertEquals(200, quote.status(), quote.message());
        BigDecimal expected = quote.data().path("convertedAmount").decimalValue();
        assertTrue(expected.signum() > 0);

        Reply converted = post("/api/converter/convert", ama.token(), Map.of("from", "GHS", "to", "USD",
                "amount", 76, "expectedRate", quote.data().path("rate").decimalValue(), "idempotencyKey", "c1"));
        assertEquals(200, converted.status(), converted.message());
        assertMoney("76", balance(ama, "GHS"));
        assertMoney(expected.toPlainString(), balance(ama, "USD"));
        assertEquals(1, get("/api/converter/history", ama.token()).data().size());

        // A rate that is no longer the live one is refused
        Reply stale = post("/api/converter/convert", ama.token(), Map.of("from", "GHS", "to", "USD",
                "amount", 10, "expectedRate", 99, "idempotencyKey", "c2"));
        assertEquals(400, stale.status());
        assertMoney("76", balance(ama, "GHS"));
    }

    // ================================================================== national payouts

    @Test
    void aBankTransferGoesThroughPaystack() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        UUID bank = bankOnBothGateways("GH");
        paystackWillPay("pending");

        Reply sent = payBank(ama, bank, "b1");
        assertEquals(200, sent.status(), sent.message());
        assertEquals("PENDING", sent.data().path("status").asString().toUpperCase());
        assertMoney("40", balance(ama, "GHS"));
        assertFalse(called("Flutterwave"));
        assertFalse(called("Onafriq"), "national payments never use Onafriq");

        String reference = gatewayReference(sent);
        paystackWebhook("transfer.success", reference, 1000, "GHS");
        assertEquals("SUCCESS", status(sent));
        assertMoney("40", balance(ama, "GHS"));
    }

    @Test
    void flutterwavePaysWhenPaystackRefusesTheTransfer() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        UUID bank = bankOnBothGateways("GH");
        paystackWillPay("pending");
        gatewayFails("Paystack /transfer", false);
        gatewaySays("Flutterwave /transfers", """
                {"status":"success","data":{"id":77,"status":"NEW"}}""");

        Reply sent = payBank(ama, bank, "b1");
        assertEquals(200, sent.status(), sent.message());
        assertTrue(called("Flutterwave"));
        assertEquals("FLUTTERWAVE", gatewayOf(sent));
        assertMoney("40", balance(ama, "GHS"));
    }

    @Test
    void anUnansweredTransferStaysPendingAndIsNotSentTwice() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        UUID bank = bankOnBothGateways("GH");
        paystackWillPay("pending");
        gatewayFails("Paystack /transfer", true);
        gatewaySays("Flutterwave /transfers", """
                {"status":"success","data":{"id":78,"status":"NEW"}}""");

        Reply sent = payBank(ama, bank, "b1");
        assertEquals(200, sent.status(), sent.message());
        assertEquals("PENDING", sent.data().path("status").asString().toUpperCase());
        assertFalse(gatewayCalls.contains("Flutterwave /transfers"), "an unknown outcome must not fail over");
        assertMoney("40", balance(ama, "GHS"));
    }

    @Test
    void theMoneyComesBackWhenBothGatewaysRefuse() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        UUID bank = bankOnBothGateways("GH");
        paystackWillPay("pending");
        gatewayFails("Paystack /transfer", false);
        gatewayFails("Flutterwave /transfers", false);

        Reply sent = payBank(ama, bank, "b1");
        assertEquals(502, sent.status(), sent.message());
        assertTrue(sent.message().contains("returned"), sent.message());
        assertMoney("50", balance(ama, "GHS"));
    }

    @Test
    void aMobileMoneyWalletIsPaidThroughPaystack() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        paystackWillPay("success");
        UUID mtn = db.queryForObject("""
                select p.id from momo_providers p join gateways g on g.id = p.gateway_id
                where g.code = 'PAYSTACK' and p.code = 'MTN' and p.country_code = 'GH'""", UUID.class);

        Reply verified = post("/api/payments/verify-account", ama.token(), Map.of(
                "destinationType", "MOBILE_MONEY", "destinationId", mtn, "accountNumber", "0241234567"));
        assertEquals(200, verified.status(), verified.message());

        Reply sent = post("/api/payments/pay", ama.token(), Map.of("pin", PIN, "idempotencyKey", "m1",
                "transfer", Map.of("amount", 10, "currencyCode", "GHS"),
                "mobileMoney", Map.of("verificationToken", verified.data().path("verificationToken").asString()),
                "transactionType", "CASH_OUT_MOMO"));
        assertEquals(200, sent.status(), sent.message());
        assertEquals("SUCCESS", sent.data().path("status").asString().toUpperCase());
        assertMoney("40", balance(ama, "GHS"));
    }

    @Test
    void aNationalPayoutInAForeignCurrencyIsRefused() {
        User ama = register("Ama", "GH");
        fund(ama, 100);
        createAccount(ama, "USD");
        post("/api/converter/convert", ama.token(), Map.of("from", "GHS", "to", "USD", "amount", 76,
                "idempotencyKey", "c1"));
        UUID bank = bankOnBothGateways("GH");
        paystackWillPay("pending");
        String token = verifyBank(ama, bank, null);

        Reply sent = post("/api/payments/pay", ama.token(), bankPayment("USD", 2, "u1", token));
        assertEquals(400, sent.status());
        assertTrue(sent.message().contains("GHS"), sent.message());
        assertFalse(gatewayCalls.contains("Paystack /transfer"));
    }

    // ================================================================== bills

    @Test
    void aBillIsPaidOnceFromTheNationalCurrency() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        Reply providers = get("/api/bill-providers", ama.token());
        assertEquals(200, providers.status(), providers.message());
        assertTrue(providers.data().size() > 0);
        UUID provider = db.queryForObject(
                "select id from bill_providers where country_code = 'GH' and active limit 1", UUID.class);
        gatewaySays("Flutterwave /validate", """
                {"status":"success","message":"ok","data":{"name":"Ama Mensah","customer":"0241234567"}}""");
        gatewaySays("Flutterwave /payment", """
                {"status":"success","message":"ok","data":{"reference":"x","flw_ref":"FLW1","amount":5}}""");

        Reply validated = post("/api/bill-providers/validate", ama.token(),
                Map.of("providerId", provider, "customerReference", "0241234567"));
        assertEquals(200, validated.status(), validated.message());

        Map<String, Object> bill = Map.of("pin", PIN, "idempotencyKey", "bill-1", "providerId", provider,
                "customerReference", "0241234567", "amount", 5, "currencyCode", "GHS");
        Reply paid = post("/api/bill-providers/pay", ama.token(), bill);
        assertEquals(200, paid.status(), paid.message());
        assertEquals(200, post("/api/bill-providers/pay", ama.token(), bill).status());
        assertMoney("45", balance(ama, "GHS"));
        assertEquals(1, get("/api/bill-providers/history", ama.token()).data().size());
        assertEquals(1, get("/api/bill-providers/linked", ama.token()).data().size());
    }

    // ================================================================== cross-border

    @Test
    void theRateIsShownAndStoredBeforeMoneyCrossesABorder() {
        User ama = register("Ama", "GH");
        User wanjiru = register("Wanjiru", "KE");
        fund(ama, 50);

        Reply quote = post("/api/remittance/quote", ama.token(),
                Map.of("amount", 10, "sourceCurrencyCode", "GHS", "destinationCountryCode", "KE"));
        assertEquals(200, quote.status(), quote.message());
        assertEquals("KES", quote.data().path("destinationCurrencyCode").asString());
        BigDecimal rate = quote.data().path("exchangeRate").decimalValue();
        BigDecimal arrives = quote.data().path("destinationAmount").decimalValue();
        BigDecimal totalDebit = quote.data().path("totalDebit").decimalValue();
        assertTrue(rate.signum() > 0 && arrives.signum() > 0);

        Map<String, Object> send = Map.of("pin", PIN, "idempotencyKey", "r1",
                "quoteId", quote.data().path("quoteId").asString(), "channel", "USER",
                "recipientUserId", wanjiru.id());
        Reply sent = post("/api/remittance/send", ama.token(), send);
        assertEquals(200, sent.status(), sent.message());
        assertMoney(new BigDecimal("50").subtract(totalDebit).toPlainString(), balance(ama, "GHS"));
        assertMoney(arrives.toPlainString(), balance(wanjiru, "KES"));

        BigDecimal stored = db.queryForObject("select exchange_rate from remittances where sender_id = ?",
                BigDecimal.class, ama.id());
        assertEquals(0, rate.setScale(6, java.math.RoundingMode.HALF_UP)
                .compareTo(stored.setScale(6, java.math.RoundingMode.HALF_UP)));
        assertEquals(1, get("/api/remittance/history", ama.token()).data().size());

        // A quote pays for one transfer only
        Map<String, Object> again = new LinkedHashMap<>(send);
        again.put("idempotencyKey", "r2");
        assertEquals(400, post("/api/remittance/send", ama.token(), again).status());
        assertMoney(arrives.toPlainString(), balance(wanjiru, "KES"));

        // Same country is not a remittance
        assertEquals(400, post("/api/remittance/quote", ama.token(),
                Map.of("amount", 10, "sourceCurrencyCode", "GHS", "destinationCountryCode", "GH")).status());
    }

    @Test
    void aBankAbroadIsPaidThroughOnafriqOnly() {
        User ama = register("Ama", "GH");
        fund(ama, 50);
        UUID bank = bank("ONAFRIQ", "KE", "Test Bank " + unique(), "OF-" + unique());
        gatewaySays("Onafriq /recipients", """
                {"status":true,"data":{"id":"rcp_1"}}""");
        gatewaySays("Onafriq /transfers", """
                {"success":true,"data":{"tx_ref":"OF-TX-1"}}""");

        String token = verifyBank(ama, bank, "KE");
        Reply quote = post("/api/remittance/quote", ama.token(),
                Map.of("amount", 10, "sourceCurrencyCode", "GHS", "destinationCountryCode", "KE"));
        Reply sent = post("/api/remittance/send", ama.token(), Map.of("pin", PIN, "idempotencyKey", "x1",
                "quoteId", quote.data().path("quoteId").asString(), "channel", "BANK",
                "recipientName", "Wanjiru Kamau", "verificationToken", token));

        assertEquals(200, sent.status(), sent.message());
        assertTrue(called("Onafriq"));
        assertFalse(called("Paystack"));
        assertFalse(called("Flutterwave"));
        assertMoney(new BigDecimal("50").subtract(quote.data().path("totalDebit").decimalValue()).toPlainString(),
                balance(ama, "GHS"));
    }

    // ================================================================== every other service

    @Test
    void savingsInvestmentsAndChallengesWorkAgainstTheRealSchema() {
        User ama = register("Ama", "GH");
        fund(ama, 200);

        Reply goal = post("/api/zbanking/savings", ama.token(), Map.of("savingsName", "Rent",
                "currencyCode", "GHS", "initialDeposit", 20, "targetAmount", 100));
        assertEquals(200, goal.status(), goal.message());
        String goalId = db.queryForObject("select id::text from goals where user_id = ?", String.class, ama.id());
        String goals = "/api/zbanking/savings/" + goalId;
        assertOk(post(goals + "/deposit", ama.token(), Map.of("amount", 10)));
        assertOk(post(goals + "/withdraw", ama.token(), Map.of("amount", 5)));
        assertOk(send("PUT", goals + "/auto-save", ama.token(), Map.of("amount", 5, "frequency", "WEEKLY")));
        assertOk(post(goals + "/freeze", ama.token(), Map.of("days", 2)));
        assertEquals(400, post(goals + "/deposit", ama.token(), Map.of("amount", 1)).status());
        assertOk(post(goals + "/unfreeze", ama.token(), Map.of()));
        assertOk(get("/api/zbanking/savings/activity", ama.token()));
        assertOk(send("DELETE", goals, ama.token(), Map.of()));
        assertMoney("200", balance(ama, "GHS"));

        Reply invested = post("/api/zinvest/invest", ama.token(), Map.of("name", "Index fund",
                "investmentType", "ETF", "symbol", "IDX", "quantity", 2, "buyPrice", 10, "currencyCode", "GHS"));
        assertOk(invested);
        assertOk(get("/api/zinvest/portfolio", ama.token()));
        String investment = db.queryForObject("select id::text from investments where user_id = ?", String.class,
                ama.id());
        assertOk(post("/api/zinvest/" + investment + "/sell", ama.token(), Map.of()));

        Reply challenges = get("/api/zgrow/challenges", ama.token());
        assertOk(challenges);
        UUID challenge = db.queryForObject("select id from challenges where active limit 1", UUID.class);
        assertOk(get("/api/zgrow/challenges/" + challenge, ama.token()));
        assertOk(post("/api/zgrow/challenges/enroll", ama.token(),
                Map.of("challengeId", challenge, "targetAmount", 50)));
        String enrolled = db.queryForObject("select id::text from user_challenges where user_id = ?", String.class,
                ama.id());
        assertOk(post("/api/zgrow/challenges/" + enrolled + "/progress", ama.token(), Map.of("amount", 5)));
        for (String path : List.of("rewards", "tutorials", "gamification", "savings", "challenges/declined",
                "myChallenges", "myChallenges/" + enrolled, "sources")) {
            assertOk(get("/api/zgrow/" + path, ama.token()));
        }
        assertOk(send("PUT", "/api/zgrow/gamification", ama.token(), Map.of("challengesEnabled", false)));
    }

    @Test
    void theRemainingScreensLoadForANewUser() {
        User ama = register("Ama", "GH");
        User kofi = register("Kofi", "GH");
        fund(ama, 20);

        for (String path : List.of("/api/history", "/api/notifications", "/api/qr/new", "/api/users/qr_me/GHS",
                "/api/cards/saved", "/api/cards/userCards", "/api/cards/otherCards", "/api/zbanking/userAccounts",
                "/api/zbanking/insights/MONTHLY", "/api/zbanking/loans", "/api/zbanking/loans/eligibility",
                "/api/secure/status", "/api/secure/login-history", "/api/secure/fraud-alerts",
                "/api/zvoice/history", "/api/zvoice/fraud-alerts", "/api/converter/rates?base=GHS",
                "/api/remittance/rates?source=GHS&destination=KES", "/api/reference/countries",
                "/api/reference/currencies", "/api/reference/provider-categories", "/api/reference/banks?country=GH",
                "/api/payment-channels?countryCode=GH", "/api/search/search-contacts/" + kofi.phone(),
                "/api/search/search-contacts/Kofi", "/api/search/search-contacts/MTN",
                "/api/search/search-contact/" + kofi.id() + "%2BP2P_TRANSFER")) {
            assertOk(path, get(path, ama.token()));
        }
        assertOk(post("/api/accounts/supportedCurrencies", ama.token(), Map.of()));

        assertOk(send("PUT", "/api/zbanking/budget/set", ama.token(),
                Map.of("limit", 100, "currencyCode", "GHS", "period", "MONTHLY")));
        assertOk(get("/api/zbanking/budget/GHS/MONTHLY", ama.token()));
        assertOk(post("/api/secure/biometric", ama.token(), Map.of("enabled", true, "type", "FINGERPRINT")));
        assertOk(post("/api/secure/2fa", ama.token(), Map.of("enabled", true, "method", "EMAIL")));
        assertOk(post("/api/secure/fraud-protection", ama.token(), Map.of("enabled", true)));
        assertOk(post("/api/secure/preferences", ama.token(), Map.of("darkMode", true)));
        assertOk(post("/api/zvoice/command", ama.token(),
                Map.of("commandType", "CHAT", "transcript", "what is my balance")));
        assertOk(post("/api/users/pin/verify", ama.token(),
                Map.of("pin", PIN)));
        assertOk(post("/api/users/refresh", ama.token(), Map.of()));
        assertOk(post("/api/users/pin/change", ama.token(), Map.of("currentPin", PIN, "newPin", "7392")));
        assertOk(post("/api/users/password/change", ama.token(),
                Map.of("currentPassword", PASSWORD, "newPassword", "An0ther-secret!")));
        assertOk(post("/api/users/password/forgot", ama.token(), Map.of()));
    }

    @Test
    void aFailedWalletPaymentCanBeRetried() {
        User ama = register("Ama", "GH");
        User kofi = register("Kofi", "GH");

        assertEquals(400, post("/api/payments/pay", ama.token(), walletPayment(kofi, "GHS", 5, "f1", PIN)).status());
        UUID failed = db.queryForObject("select id from transactions where sender_id = ? and status = 'FAILED'",
                UUID.class, ama.id());
        fund(ama, 20);
        assertOk(post("/api/payments/retry/" + failed + "/check", ama.token(), Map.of()));
        assertOk(post("/api/payments/retry/" + failed, ama.token(), Map.of("pin", PIN)));
        assertMoney("15", balance(ama, "GHS"));
        assertMoney("5", balance(kofi, "GHS"));
    }

    private static void assertOk(Reply reply) {
        assertEquals(200, reply.status(), reply.message());
    }

    private static void assertOk(String what, Reply reply) {
        assertEquals(200, reply.status(), what + ": " + reply.message());
    }

    // ================================================================== helpers

    private static String unique() {
        return String.valueOf(ThreadLocalRandom.current().nextInt(10_000_000, 99_999_999));
    }

    private User register(String firstName, String country) {
        String id = unique();
        String email = firstName.toLowerCase() + id + "@example.test";
        String phone = (country.equals("KE") ? "+2547" : "+2332") + id;
        Reply reply = post("/api/users/register", null, Map.of("termsConsent", true, "firstName", firstName,
                "lastName", "Tester", "email", email, "phoneNumber", phone, "countryCode", country,
                "password", PASSWORD, "pin", PIN));
        assertEquals(200, reply.status(), reply.message());
        return new User(UUID.fromString(reply.data().path("userId").asString()),
                reply.data().path("token").asString(), email, phone, country);
    }

    private User officer() {
        User officer = register("Officer", "GH");
        db.update("update users set user_type = 'KYC_OFFICER' where id = ?", officer.id());
        Reply login = post("/api/users/login", null, Map.of("email", officer.email(), "password", PASSWORD));
        return new User(officer.id(), login.data().path("token").asString(), officer.email(), officer.phone(), "GH");
    }

    private void fund(User user, int amount) {
        gatewaySays("Paystack /transaction/initialize", """
                {"status":true,"data":{"authorization_url":"https://pay.test/x","access_code":"abc"}}""");
        Reply checkout = post("/api/topup/checkout", user.token(), Map.of("amount", amount, "currencyCode", "GHS"));
        assertEquals(200, checkout.status(), checkout.message());
        paystackWebhook("charge.success", reference(checkout), amount * 100, "GHS");
        gatewayCalls.clear();
    }

    private static String reference(Reply checkout) {
        return checkout.data().path("reference").asString();
    }

    private void paystackWebhook(String event, String reference, int minorUnits, String currency) {
        try {
            String body = json.writeValueAsString(Map.of("event", event,
                    "data", Map.of("reference", reference, "amount", minorUnits, "currency", currency)));
            Mac mac = Mac.getInstance("HmacSHA512");
            mac.init(new SecretKeySpec(paystackSecret.getBytes(StandardCharsets.UTF_8), "HmacSHA512"));
            String signature = HexFormat.of().formatHex(mac.doFinal(body.getBytes(StandardCharsets.UTF_8)));
            HttpResponse<String> response = client.send(request("/api/payments/paystack/webhook", null)
                    .header("Content-Type", "application/json")
                    .header("x-paystack-signature", signature)
                    .POST(HttpRequest.BodyPublishers.ofString(body)).build(), HttpResponse.BodyHandlers.ofString());
            assertEquals(200, response.statusCode());
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private void createAccount(User user, String currency) {
        Reply reply = post("/api/accounts/new/fiat", user.token(),
                Map.of("accountName", currency + " account", "currencyCode", currency));
        assertEquals(200, reply.status(), reply.message());
    }

    private BigDecimal balance(User user, String currency) {
        Reply reply = get("/api/accounts/balances", user.token());
        for (JsonNode account : reply.data().path("fiatBalances")) {
            if (currency.equals(account.path("currency").asString())) {
                return account.path("balance").decimalValue();
            }
        }
        throw new AssertionError("no " + currency + " account: " + reply.body());
    }

    private static void assertMoney(String expected, BigDecimal actual) {
        assertEquals(0, new BigDecimal(expected).compareTo(actual), "expected " + expected + " but was " + actual);
    }

    private int tier(User user) {
        return get("/api/users/me", user.token()).data().path("user").path("kycTier").asInt();
    }

    private void assertKycStatus(User user, String expected) {
        String stored = db.queryForObject(
                "select verification_status from user_kyc_documents where user_id = ? order by submitted_at desc limit 1",
                String.class, user.id());
        assertEquals(expected, stored);
        assertEquals(200, get("/api/users/me/profile", user.token()).status());
    }

    private static Map<String, Object> walletPayment(User to, String currency, int amount, String key, String pin) {
        return Map.of("pin", pin, "idempotencyKey", key,
                "transfer", Map.of("amount", amount, "currencyCode", currency),
                "appUser", Map.of("userId", to.id()),
                "transactionType", "P2P_TRANSFER");
    }

    private UUID bank(String gateway, String country, String name, String code) {
        UUID id = UUID.randomUUID();
        String template = "select id from banks where country_code = 'GH' limit 1";
        db.update("""
                insert into banks (id, name, code, country_code, gateway, active, type, currency_code, country,
                                   created_at, updated_at)
                select ?, ?, ?, ?, ?, 'ACTIVE', type, currency_code, country, now(), now()
                from banks where id = (""" + template + ")", id, name, code, country, gateway);
        return id;
    }

    // A bank that both national gateways list under the same name, as the provider sync would store it
    private UUID bankOnBothGateways(String country) {
        String name = "Failover Bank " + unique();
        UUID id = bank("PAYSTACK", country, name, "PS-" + unique());
        bank("FLUTTERWAVE", country, name, "FW-" + unique());
        return id;
    }

    private void paystackWillPay(String transferStatus) {
        gatewaySays("Paystack /bank/resolve", """
                {"status":true,"data":{"account_name":"KOFI MENSAH","account_number":"0011223344"}}""");
        gatewaySays("Paystack /transferrecipient", """
                {"status":true,"data":{"recipient_code":"RCP_test"}}""");
        gatewaySays("Paystack /transfer", """
                {"status":true,"data":{"transfer_code":"TRF_test","status":"%s"}}""".formatted(transferStatus));
    }

    private String verifyBank(User user, UUID bank, String country) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("destinationType", "BANK");
        body.put("destinationId", bank);
        body.put("accountNumber", "0011223344");
        body.put("countryCode", country);
        Reply reply = post("/api/payments/verify-account", user.token(), body);
        assertEquals(200, reply.status(), reply.message());
        return reply.data().path("verificationToken").asString();
    }

    private static Map<String, Object> bankPayment(String currency, int amount, String key, String token) {
        return Map.of("pin", PIN, "idempotencyKey", key,
                "transfer", Map.of("amount", amount, "currencyCode", currency),
                "bank", Map.of("verificationToken", token),
                "transactionType", "CASH_OUT_BANK");
    }

    private Reply payBank(User user, UUID bank, String key) {
        String token = verifyBank(user, bank, null);
        gatewayCalls.clear();
        return post("/api/payments/pay", user.token(), bankPayment("GHS", 10, key, token));
    }

    private Map<String, Object> row(Reply payment) {
        return db.queryForMap("select * from transactions where id = ?",
                UUID.fromString(payment.data().path("transactionId").asString()));
    }

    private String status(Reply payment) {
        return (String) row(payment).get("status");
    }

    private String gatewayOf(Reply payment) {
        return (String) row(payment).get("gateway");
    }

    private String gatewayReference(Reply payment) {
        return LedgerOperations.gatewayReference(transaction(payment));
    }

    private com.zentrapay.backend.entity.TransactionModel transaction(Reply payment) {
        com.zentrapay.backend.entity.TransactionModel t = new com.zentrapay.backend.entity.TransactionModel();
        t.setId(UUID.fromString(payment.data().path("transactionId").asString()));
        t.setInternalReferenceId((String) row(payment).get("internal_reference_id"));
        return t;
    }

    private Reply upload(User user, String type) {
        try {
            String boundary = "----zentrapay" + unique();
            ByteArrayOutputStream body = new ByteArrayOutputStream();
            body.write(("--" + boundary + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"id.png\"\r\n"
                    + "Content-Type: image/png\r\n\r\n").getBytes(StandardCharsets.UTF_8));
            body.write(new byte[]{(byte) 0x89, 'P', 'N', 'G', 1, 2, 3});
            body.write(("\r\n--" + boundary + "--\r\n").getBytes(StandardCharsets.UTF_8));
            return read(request("/api/users/me/documents/" + type, user.token())
                    .header("Content-Type", "multipart/form-data; boundary=" + boundary)
                    .POST(HttpRequest.BodyPublishers.ofByteArray(body.toByteArray())).build());
        } catch (java.io.IOException e) {
            throw new IllegalStateException(e);
        }
    }

    private HttpRequest.Builder request(String path, String token) {
        HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path));
        return token == null ? builder : builder.header("Authorization", "Bearer " + token);
    }

    private Reply get(String path, String token) {
        return read(request(path, token).GET().build());
    }

    private Reply post(String path, String token, Object body) {
        return send("POST", path, token, body);
    }

    private Reply send(String method, String path, String token, Object body) {
        return read(request(path, token).header("Content-Type", "application/json")
                .method(method, HttpRequest.BodyPublishers.ofString(json.writeValueAsString(body))).build());
    }

    private Reply read(HttpRequest request) {
        try {
            HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
            String text = response.body() == null || response.body().isBlank() ? "{}" : response.body();
            return new Reply(response.statusCode(), json.readTree(text));
        } catch (java.io.IOException e) {
            throw new IllegalStateException(e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException(e);
        }
    }
}
