package com.zentrapay.backend.controller;

import com.zentrapay.backend.services.AccountFundingService;
import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.dto.response.transaction.CheckoutResponseDTO;
import com.zentrapay.backend.dto.request.transaction.TopupRequestDTO;
import com.zentrapay.backend.dto.request.transaction.SavedCardDTOs;
import com.zentrapay.backend.dto.response.transaction.TopupVerifyDTO;
import com.zentrapay.backend.services.SavedCardChargeService;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Account top-up, as called by the app's top-up screen.
 *
 * <pre>
 * POST /api/topup/checkout      start a top-up checkout; the reply names the gateway used
 *                              (/paystack and /flutterwave are older names for the same call)
 * POST /api/topup/card         top up by charging a saved card (PIN)       -> SUCCESS / PENDING / FAILED
 * GET  /api/topup/verify/{ref}  where the top-up stands (SUCCESS / PENDING / FAILED)
 * </pre>
 * Nothing is credited by these calls: the account is credited only after the gateway confirms the payment
 * (webhook, or {@code verify} asking the gateway directly), with the amount re-checked.
 */
@RestController
@RequestMapping("/api/topup")
@RequiredArgsConstructor
public class TopupController {

    private final AccountFundingService accountFundingService;
    private final SavedCardChargeService savedCardChargeService;

    // The server picks the gateway (Paystack, then Flutterwave); the two older paths behave the same
    @PostMapping({"/checkout", "/paystack", "/flutterwave"})
    public ResponseEntity<ApiResponse<CheckoutResponseDTO>> checkout(
            @CurrentUser AuthenticatedUser user, @Valid @RequestBody TopupRequestDTO request) {
        return ResponseEntity.ok(ApiResponse.success(
                accountFundingService.startCheckout(user.getUserId(), request.amount(), request.currencyCode(),
                        Boolean.TRUE.equals(request.saveCard())),
                "Checkout created"));
    }

    /**
     * Tops up by charging a saved card; the transaction PIN authorises it.
     */
    @PostMapping("/card")
    public ResponseEntity<ApiResponse<TopupVerifyDTO>> card(
            @CurrentUser AuthenticatedUser user, @Valid @RequestBody SavedCardDTOs.ChargeCardRequest request) {
        return ResponseEntity.ok(ApiResponse.success(
                savedCardChargeService.chargeCard(user.getUserId(), request.cardId(), request.amount(),
                        request.currencyCode(), request.pin()),
                "Card charged"));
    }

    @GetMapping("/verify/{reference}")
    public ResponseEntity<ApiResponse<TopupVerifyDTO>> verify(
            @CurrentUser AuthenticatedUser user, @PathVariable String reference) {
        return ResponseEntity.ok(ApiResponse.success(
                accountFundingService.verifyTopup(user.getUserId(), reference), "Top-up status"));
    }
}
