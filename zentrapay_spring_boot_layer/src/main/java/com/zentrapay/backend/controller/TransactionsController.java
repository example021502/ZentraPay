package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.dto.gateway.GatewayCustomerDTO;
import com.zentrapay.backend.dto.transaction.*;
import com.zentrapay.backend.dto.transaction.requests.TransactionRequest;
import com.zentrapay.backend.dto.transaction.requests.VerifyAccountRequestDTO;
import com.zentrapay.backend.dto.transaction.response.CheckoutResponseDTO;
import com.zentrapay.backend.dto.transaction.response.TransactionResponse;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.QRCodeService;
import com.zentrapay.backend.services.AccountFundingService;
import com.zentrapay.backend.services.TransactionRetryService;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;
import java.math.BigDecimal;
import java.util.UUID;

/**
 * Transaction history — API_CONTRACT.md §5.
 * GET /api/transactions?page=&size= -> paginated history for the authenticated user
 */
@RestController
@RequestMapping("/api/transactions")
@RequiredArgsConstructor
public class TransactionsController {

    private final TransactionsServices transactionsServices;
    private final AccountFundingService accountFundingService;
    private final QRCodeService qrCodeService;
    private final TransactionRetryService transactionRetryService;

    @GetMapping("/history")
    public ResponseEntity<ApiResponse<TransactionPageDTO>> history(
            @CurrentUser AuthenticatedUser user,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "5") int size) {
        TransactionPageDTO result = transactionsServices.getHistory(user.getUserId(), page, size);
        return ResponseEntity.ok(ApiResponse.success(result, "Transactions retrieved"));
    }


    /**
     * Sends money. The signed-in user is the sender.
     */
    @PostMapping({"/initialize", "/pay"})
    public ResponseEntity<ApiResponse<TransactionResponse>> initialize(
            @CurrentUser AuthenticatedUser user,
            @Valid @RequestBody TransactionRequest request) {
        TransactionResponse transaction = transactionsServices.initialize(user.getUserId(), request);
        return ResponseEntity.ok(ApiResponse.success(transaction, messageFor(transaction)));
    }

    /**
     * Retry, step 1: are the sender and the receiver of this failed payment still valid? (no PIN, nothing moves)
     */
    @PostMapping("/retry/{transactionId}/check")
    public ResponseEntity<ApiResponse<RetryDTOs.RetryCheckDTO>> checkRetry(
            @CurrentUser AuthenticatedUser user, @PathVariable UUID transactionId) {
        RetryDTOs.RetryCheckDTO check = transactionRetryService.check(user.getUserId(), transactionId);
        return ResponseEntity.ok(ApiResponse.success(check, check.message()));
    }

    /**
     * Retry, step 2: with the PIN, checks again and makes the payment again.
     */
    @PostMapping("/retry/{transactionId}")
    public ResponseEntity<ApiResponse<TransactionResponse>> retry(
            @CurrentUser AuthenticatedUser user, @PathVariable UUID transactionId,
            @Valid @RequestBody RetryDTOs.RetryRequest request) {
        TransactionResponse transaction = transactionRetryService.retry(user.getUserId(), transactionId, request.pin());
        return ResponseEntity.ok(ApiResponse.success(transaction, messageFor(transaction)));
    }

    /**
     * Asks the payment providers who own a bank account / mobile-money wallet (nothing is debited).
     */
    @PostMapping("/verify-account")
    public ResponseEntity<ApiResponse<VerifiedAccountDTO>> verifyAccount(
            @CurrentUser AuthenticatedUser user,
            @Valid @RequestBody VerifyAccountRequestDTO request) {
        return ResponseEntity.ok(ApiResponse.success(
                transactionsServices.verifyAccount(user.getUserId(), request), "Account checked"));
    }

    /**
     * Starts a account top-up and returns what the app needs to open the checkout.
     */
    @GetMapping("/paystack/access-code")
    public ResponseEntity<ApiResponse<CheckoutResponseDTO>> accessCode(
            @CurrentUser AuthenticatedUser user,
            @RequestParam BigDecimal amount,
            @RequestParam String currencyCode) {
        CheckoutResponseDTO checkout =
                accountFundingService.startCheckout(user.getUserId(), amount, currencyCode, false);
        return ResponseEntity.ok(ApiResponse.success(checkout, "Checkout created"));
    }

    @PostMapping("/paystack/customer")
    public ResponseEntity<ApiResponse<GatewayCustomerDTO>> paystackCustomer(@CurrentUser AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(
                accountFundingService.customerOn(user.getUserId(), Datatypes.Gateway.PAYSTACK), "Paystack customer ready"));
    }

    @PostMapping("/flutterwave/customer")
    public ResponseEntity<ApiResponse<GatewayCustomerDTO>> flutterwaveCustomer(@CurrentUser AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(
                accountFundingService.customerOn(user.getUserId(), Datatypes.Gateway.FLUTTERWAVE), "Flutterwave customer ready"));
    }

    /**
     * QR code (PNG) for an account.
     */
    @GetMapping(value = "/{accountId}/qr", produces = MediaType.IMAGE_PNG_VALUE)
    public ResponseEntity<byte[]> getAccountQRCode(@CurrentUser AuthenticatedUser user,
                                                   @PathVariable UUID accountId) throws IOException {
        return ResponseEntity.ok(qrCodeService.generateQRCodeForAccount(user.getUserId(), accountId));
    }

    // Message shown to the user: instant payments are done, bank payouts are still on their way
    private String messageFor(TransactionResponse transaction) {
        return transaction.status() == Datatypes.TransactionStatus.SUCCESS
                ? "Payment successful"
                : "Payment submitted. We will notify you once it is complete.";
    }
}
