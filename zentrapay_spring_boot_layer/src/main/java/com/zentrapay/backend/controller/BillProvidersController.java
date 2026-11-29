package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.bill.*;
import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import com.zentrapay.backend.service.bill.UserBillProvidersServices;
import com.zentrapay.backend.service.bill.BillProvidersServices;
import com.zentrapay.backend.dto.bill.LinkedBillProviderDTO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Bill providers and bill payments.
 * <pre>
 * GET  /api/bill-providers            bill provider directory (country of the signed-in user)
 * POST /api/bill-providers/validate   check a meter / smartcard / phone number before paying
 * POST /api/bill-providers/pay        pay a bill from an account
 * GET  /api/bill-providers/linked     biller accounts I have paid before
 * GET  /api/bill-providers/history    my recent bill payments
 * </pre>
 */
@RestController
@RequestMapping("/api/bill-providers")
@RequiredArgsConstructor
public class BillProvidersController {

    private final UserBillProvidersServices userBillProvidersServices;
    private final BillProvidersServices billProvidersServices;

    @GetMapping({"", "/list"})
    public ResponseEntity<ApiResponse<List<BillProviderDTO>>> list(
            @CurrentUser AuthenticatedUser user,
            @RequestParam(required = false) String countryCode) {
        // The JWT country scopes the directory, so the app never has to send its own country
        return ResponseEntity.ok(ApiResponse.success(
                userBillProvidersServices.listProviders(user.getUserId(), countryCode), "Bill providers retrieved"));
    }

    @PostMapping("/validate")
    public ResponseEntity<ApiResponse<ValidateResponseDTO>> validate(@Valid @RequestBody ValidateRequestDTO request) {
        return ResponseEntity.ok(ApiResponse.success(userBillProvidersServices.validate(request), "Validation completed"));
    }

    @PostMapping("/pay")
    public ResponseEntity<ApiResponse<PayResponseDTO>> pay(
            @CurrentUser AuthenticatedUser user,
            @Valid @RequestBody PayRequestDTO request) {
        return ResponseEntity.ok(ApiResponse.success(userBillProvidersServices.pay(user.getUserId(), request), "Bill payment processed"));
    }

    // The biller accounts the user has paid before
    @GetMapping("/linked")
    public ResponseEntity<ApiResponse<List<LinkedBillProviderDTO>>> linked(@CurrentUser AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(
                billProvidersServices.getAccounts(user.getUserId()), "Saved billers retrieved"));
    }

    @GetMapping("/history")
    public ResponseEntity<ApiResponse<List<BillPaymentHistoryDTO>>> history(@CurrentUser AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(userBillProvidersServices.history(user.getUserId()), "Bill payment history retrieved"));
    }

}
