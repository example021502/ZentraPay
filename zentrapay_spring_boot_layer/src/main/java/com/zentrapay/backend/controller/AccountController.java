package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.dto.accounts.*;
import com.zentrapay.backend.services.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * Wallets & Balances - API_CONTRACT.md se3.
 * GET  /api/wallets                     -> fiat + crypto wallets for the user
 * POST /api/wallets/fiat                -> create a fiat wallet
 * POST /api/wallets/supportedCurrencies -> supported currencies (frontend contract)
 */
@RestController
@RequestMapping("/api/accounts")
@RequiredArgsConstructor
public class AccountController {

    private final AccountsServices accountsServices;

    @GetMapping("/all")
    public ResponseEntity<ApiResponse<AccountsResponse>> getAccountsBalances(@CurrentUser AuthenticatedUser user) {
        AccountsResponse balances = accountsServices.all(user.getUserId());
        return ResponseEntity.ok(ApiResponse.success(balances, "Accounts retrieved"));
    }

    @PostMapping("/new/fiat")
    public ResponseEntity<ApiResponse<FiatAccounts>> newAccount(
            @CurrentUser AuthenticatedUser user,
            @Valid @RequestBody NewFiatAccountRequest request) {
        FiatAccounts account = accountsServices.newFiatAccount(
                user.getUserId(),
                request);
        return ResponseEntity.ok(ApiResponse.success(account, "Account created!"));
    }

    @PostMapping("/new/crypto")
    public ResponseEntity<ApiResponse<CryptoAccounts>> newAccount(
            @CurrentUser AuthenticatedUser user,
            @Valid @RequestBody NewCryptoAccountRequest request) {
        CryptoAccounts account = accountsServices.newCryptoAccount(
                user.getUserId(),
                request);
        return ResponseEntity.ok(ApiResponse.success(account, "Account created!"));
    }

    @PostMapping("/supportedCurrencies")
    public ResponseEntity<ApiResponse<List<SupportedCurrencies>>> getSupportedCurrencies(
            @CurrentUser AuthenticatedUser user
    ) {
        List<SupportedCurrencies> currencies = accountsServices.getSupportedCurrencies(user.getUserId());
        return ResponseEntity.ok(ApiResponse.success(currencies, "Supported currencies retrieved"));
    }
}
