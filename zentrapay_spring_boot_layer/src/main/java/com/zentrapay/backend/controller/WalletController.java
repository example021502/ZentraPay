package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.accounts.WalletRequestDTOs;
import com.zentrapay.backend.dto.accounts.WalletResponseDTOs;
import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import com.zentrapay.backend.services.wallet.CurrenciesServices;
import com.zentrapay.backend.services.wallet.WalletServices;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Pageable;
import org.jspecify.annotations.NonNull;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import javax.naming.InsufficientResourcesException;
import java.util.List;

@RestController
@RequestMapping("/api/wallet")
@RequiredArgsConstructor
public class WalletController {

    private final WalletServices walletServices;
    private final CurrenciesServices currenciesServices;

    /// ====================================================
    /// -------- GET ALL USER WALLET ACCOUNTS
    /// ====================================================
    @GetMapping("/all")
    public ResponseEntity<ApiResponse<WalletResponseDTOs.AllAccountsResponseDTO>> getAllWalletAccounts(
            @CurrentUser @NonNull AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(walletServices.all(user.getUserId()), "Accounts Retrieved."));
    }

    /// ====================================================
    /// -------- CREATING A NEW DIGITAL FIAT ACCOUNT
    /// ====================================================
    @PostMapping({"/new-digital-fiat-account", "/new-fiat-account", "/new"})
    public ResponseEntity<ApiResponse<WalletResponseDTOs.DigitalFiatAccount>> createNewDigitalFiatAccount(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid WalletRequestDTOs.NewDigitalFiatAccountRequest request
    ) {
        return ResponseEntity.ok(ApiResponse.success(walletServices.newDigitalFiatAccount(user.getUserId(), request), "Account created successfully."));
    }

    /// ====================================================
    /// -------- CREATING A NEW CRYPTO ACCOUNT
    /// ====================================================
    @PostMapping({"/new-crypto", "/new-crypto-account"})
    public ResponseEntity<ApiResponse<WalletResponseDTOs.CryptoAccount>> createNewCryptoAccount(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid WalletRequestDTOs.NewCryptoAccountRequest request
    ) {
        return ResponseEntity.ok(ApiResponse.success(walletServices.newCryptoAccount(user.getUserId(), request), "Crypto account created successfully."));
    }

    /// ====================================================
    /// -------- GETTING SUPPORTED CURRENCIES
    /// ====================================================
    @GetMapping("/supported-currencies")
    public ResponseEntity<ApiResponse<List<WalletResponseDTOs.Currency>>> getAllCurrencies(
            @CurrentUser @NonNull AuthenticatedUser user
    ) {
        return ResponseEntity.ok(ApiResponse.success(currenciesServices.getCurrencies(user.getUserId()), "Currencies Retrieved."));
    }

    /// ====================================================
    /// -------- GETTING ALL TRANSACTIONS HISTORY
    /// ====================================================
    @GetMapping("/history")
    public ResponseEntity<ApiResponse<WalletResponseDTOs.History>> transactionsHistory(
            @CurrentUser @NonNull AuthenticatedUser user,
            @PageableDefault(size = 20, sort = "createdAt", direction = Sort.Direction.DESC) Pageable page
    ) {
        return ResponseEntity.ok(ApiResponse.success(walletServices.history(user.getUserId(), page), "Transactions Retrieved."));
    }

    /// ====================================================
    /// -------- GETTING ALL TRANSACTIONS HISTORY
    /// ====================================================
    @PostMapping("/transfer")
    public ResponseEntity<ApiResponse<WalletResponseDTOs.Transaction>> transfer(
            @CurrentUser @NonNull AuthenticatedUser user,
            @RequestBody @Valid WalletRequestDTOs.TransferRequest request
    ) throws InsufficientResourcesException {
        return ResponseEntity.ok(ApiResponse.success(walletServices.pay(user.getUserId(), request), "Transaction Successful."));
    }


}