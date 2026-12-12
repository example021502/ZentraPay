//package com.zentrapay.backend.services.integration;
//
//import com.zentrapay.backend.dto.bank.BankAccountsRequestDTOs;
//import com.zentrapay.backend.dto.gateway.*;
//import com.zentrapay.backend.exception.PaymentGatewayException;
//import com.zentrapay.backend.services.common.Datatypes;
//import lombok.RequiredArgsConstructor;
//import lombok.extern.slf4j.Slf4j;
//import org.springframework.beans.factory.annotation.Value;
//import org.springframework.stereotype.Component;
//import org.springframework.transaction.annotation.Transactional;
//
//import java.util.Map;
//
//
//@Slf4j
//@Component
//@RequiredArgsConstructor
//public class AfriLinkClient {
//
//    private final GatewayHttp http;
//
//    @Value("${afrilink.base-url}")
//    private String baseUrl;
//    @Value("${afrilink.secret-key}")
//    private String secretKey;
//    @Value("${afrilink.public-key}")
//    private String publicKey;
//
//    /// =================================================================
//    /// ---------- GETTING THE SESSION ID TO INITIATE THE ACCOUNT LINKING PROCESS ....
//    /// =================================================================
//
//    @Transactional
//    public AfriLinkDTOs.AfriLinkSessionResponseDTO session(String userId) {
//        if (publicKey == null || !publicKey.startsWith("pk_")) {
//            throw new PaymentGatewayException("Bank linking is not configured on the server");
//        }
//        Map<String, Object> payload = new java.util.LinkedHashMap<>();
//        payload.put("userId", userId);
//
//        return http.post(
//                Datatypes.Gateway.AFRILINK.toString(),
//                baseUrl + "/api/connect/session",
//                secretKey,
//                payload,
//                AfriLinkDTOs.AfriLinkSessionResponseDTO.class
//        );
//
//    }
//
//    /// =================================================================
//    /// ---------- COMPLETING THE LINKING PROCESS ....
//    /// =================================================================
//
//    @Transactional
//    public AfriLinkDTOs.AfriLinkCompleteLinkingAccountResponseDTO complete(BankAccountsRequestDTOs.CompleteLinkingRequest req) {
//        if (publicKey == null || !publicKey.startsWith("pk_")) {
//            throw new PaymentGatewayException("Bank linking is not configured on the server");
//        }
//        Map<String, Object> payload = new java.util.LinkedHashMap<>();
//        payload.put("sessionId", req.sessionId());
//        payload.put("userId", req.afriLinkUserId());
//        payload.put("institution", req.institutionName());
//        payload.put("authCode", req.publicToken());
//
//        return http.post(
//                Datatypes.Gateway.AFRILINK.toString(),
//                baseUrl + "/api/connect/complete",
//                secretKey,
//                payload,
//                AfriLinkDTOs.AfriLinkCompleteLinkingAccountResponseDTO.class
//        );
//
//    }
//
//    /// =================================================================
//    /// ---------- GETTING ACCOUNT BALANCE ....
//    /// =================================================================
//
//    @Transactional
//    public AfriLinkDTOs.AfriLinkAccountBalanceResponseDTO getAccountBalance(String accountId) {
//        if (accountId.isBlank()) {
//            throw new RuntimeException("Account ID missing");
//        }
//        return http.get(
//                Datatypes.Gateway.AFRILINK.toString(),
//                baseUrl + "/api/data/accounts/:" + accountId + "/balance",
//                secretKey,
//                AfriLinkDTOs.AfriLinkAccountBalanceResponseDTO.class
//        );
//
//    }
//
//    /// =================================================================
//    /// ---------- GETTING ALL USER'S LINKED BANK ACCOUNTS ....
//    /// =================================================================
//
//    @Transactional
//    public AfriLinkDTOs.AfriLinkAllAccountsResponseDTO allAccounts(String accountId) {
//        if (accountId.isBlank()) {
//            throw new RuntimeException("Account ID missing");
//        }
//        return http.get(
//                Datatypes.Gateway.AFRILINK.toString(),
//                baseUrl + "/api/data/accounts",
//                secretKey,
//                AfriLinkDTOs.AfriLinkAllAccountsResponseDTO.class
//        );
//
//    }
//
//    /// =================================================================
//    /// ---------- GETTING ACCOUNT INFORMATION ....
//    /// =================================================================
//
//    @Transactional
//    public AfriLinkDTOs.AccountInformation accountInfo(String accountId) {
//        if (accountId.isBlank()) {
//            throw new RuntimeException("Account ID missing");
//        }
//        return http.get(
//                Datatypes.Gateway.AFRILINK.toString(),
//                baseUrl + "/api/data/accounts/:" + accountId,
//                secretKey,
//                AfriLinkDTOs.AccountInformation.class
//        );
//
//    }
//
//    /// =================================================================
//    /// ---------- DELETING / UNLINKING BANK ACCOUNT....
//    /// =================================================================
//
//    @Transactional
//    public AfriLinkDTOs.DeleteAccountResponseDTO deleteAccount(String accountId) {
//        if (accountId.isBlank()) {
//            throw new RuntimeException("Account ID missing");
//        }
//        return http.delete(
//                Datatypes.Gateway.AFRILINK.toString(),
//                baseUrl + "/api/data/accounts/:" + accountId,
//                secretKey,
//                AfriLinkDTOs.DeleteAccountResponseDTO.class
//        );
//
//    }
//
//
//}
