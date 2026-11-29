package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.dto.payment.PaymentChannelDTO;
import com.zentrapay.backend.dto.gateway.ResolveAccountResponseDTO;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import com.zentrapay.backend.service.payment.PaymentChannelsService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * Bank / mobile-money directory for the bank-transfer picker.
 * GET /api/payment-channels                -> banks/momo providers for a country
 * GET /api/payment-channels/resolve        -> verify an account number's name before sending
 */
@RestController
@RequestMapping("/api/payment-channels")
@RequiredArgsConstructor
public class PaymentChannelsController {

    private final PaymentChannelsService paymentChannelsService;

    @GetMapping
    public ResponseEntity<ApiResponse<List<PaymentChannelDTO>>> list(
            @RequestParam String countryCode,
            @RequestParam(required = false) String type) {
        List<PaymentChannelDTO> channels = paymentChannelsService.listChannels(countryCode, type);
        return ResponseEntity.ok(ApiResponse.success(channels, "Payment channels retrieved"));
    }

    @GetMapping("/resolve")
    public ResponseEntity<ApiResponse<ResolveAccountResponseDTO>> resolve(
            @CurrentUser AuthenticatedUser user,
            @RequestParam String channelCode,
            @RequestParam String accountNumber) {
        ResolveAccountResponseDTO resolved = paymentChannelsService.resolveAccount(
                user.getCountryCode(), channelCode, accountNumber);
        return ResponseEntity.ok(ApiResponse.success(resolved, "Account resolved"));
    }
}
