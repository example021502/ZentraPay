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
import org.jspecify.annotations.NonNull;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import javax.naming.InsufficientResourcesException;
import java.util.List;

@RestController
@RequestMapping("/api/providers")
@RequiredArgsConstructor
public class ProvidersController {


    /// ====================================================
    /// -------- GET ALL USER WALLET ACCOUNTS
    /// ====================================================
    @GetMapping("/verify-account")
    public ResponseEntity<ApiResponse<WalletResponseDTOs.AllAccountsResponseDTO>> getAllWalletAccounts(
            @CurrentUser @NonNull AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(walletServices.all(user.getUserId()), "Accounts Retrieved."));
    }

}