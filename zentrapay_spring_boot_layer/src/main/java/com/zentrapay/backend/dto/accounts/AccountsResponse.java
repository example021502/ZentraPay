package com.zentrapay.backend.dto.accounts;

import java.util.List;

/**
 * Top-level payload returned by GET /api/wallets - matches the frontend
 * WalletsSnapshot / API_CONTRACT.md se3: {fiatWallets:[...], cryptoWallets:[...]}.
 */
public record AccountsResponse(
        List<FiatAccounts> fiatBalances,
        List<CryptoAccounts> cryptoBalances
) {
}