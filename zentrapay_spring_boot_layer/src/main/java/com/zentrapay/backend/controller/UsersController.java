package com.zentrapay.backend.controller;

import com.zentrapay.backend.dto.common.ApiResponse;
import com.zentrapay.backend.dto.user.*;
import com.zentrapay.backend.security.AuthenticatedUser;
import com.zentrapay.backend.security.CurrentUser;
import com.zentrapay.backend.services.users.UsersServices;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import lombok.NonNull;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UsersController {
    private final UsersServices userService;

    /// ====================================================
    /// -------- REGISTERING A USER
    /// ====================================================
    @PostMapping("/register")
    public ResponseEntity<ApiResponse<UsersResponseDTOs.usersAuthResponse>> register(
            @RequestBody @Valid UsersRequestDTOs.RegisterRequestDTO request,
            HttpServletRequest req) {
        return ResponseEntity.ok(ApiResponse.success(userService.register(request, req), "Registered"));
    }

    /// ==================================================================
    /// ---------- LOGGING THE USER IN..
    /// ==================================================================
    @PostMapping("/login")
    public ResponseEntity<ApiResponse<UsersResponseDTOs.usersAuthResponse>> login(
            @RequestBody @Valid UsersRequestDTOs.LoginRequestDTO request,
            HttpServletRequest httpRequest) {
        return ResponseEntity.ok(ApiResponse.success(userService.login(request, httpRequest), "Logged in"));
    }

    /// ==================================================================
    /// ---------- GETTING THE USER, PROFILE AND KYC DOCUMENTS DATA...
    /// ==================================================================
    @GetMapping("/me")
    public ResponseEntity<ApiResponse<UsersResponseDTOs.UserInformationResponseDTO>> userInformation(
            @CurrentUser AuthenticatedUser user) {
        return ResponseEntity.ok(ApiResponse.success(userService.getMe(user.getUserId()), "Logged in"));
    }

    /// ==================================================================
    /// ---------- SEARCHING USER DATA...
    /// ==================================================================
    @GetMapping("/domestic/search-contacts/{query}")
    public ResponseEntity<ApiResponse<UsersResponseDTOs.SearchedContacts>> searchContacts(
            @CurrentUser AuthenticatedUser user,
            @RequestParam @NotBlank String query
    ) {
        return ResponseEntity.ok(ApiResponse.success(userService.searchContacts(user.getUserId(), true, query), "search successful."));
    }

    /// ==================================================================
    /// ---------- SEARCHING USER DATA...
    /// ==================================================================
    @GetMapping("/domestic/search-contact/{id}")
    public ResponseEntity<ApiResponse<UsersResponseDTOs.SearchedContact>> searchContact(
            @CurrentUser AuthenticatedUser user,
            @RequestParam @NonNull UUID txnId
    ) {
        return ResponseEntity.ok(ApiResponse.success(userService.searchContact(user.getUserId(), txnId), "search successful."));
    }


}