package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.dto.accounts.*;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.AccountsRepository;
import com.zentrapay.backend.services.AccountsLimit.AccountsLimitServices;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class AccountsServices {

    private final AccountsRepository accounts;

    @Transactional(readOnly = true)
    public FiatAccounts getFiatAccounts(UUID userId) {
        return null;
    }

    @Transactional(readOnly = true)
    public CryptoAccounts getCryptoAccounts(UUID userId) {
        return null;
    }

    @Transactional
    public NewFiatAccountRequest createFiatAccount(UUID userId, String currencyCode) {
        return null;
    }

    @Transactional
    public BigDecimal debit(UUID accountId, BigDecimal amount) {
        return accounts.debit(accountId, amount);
    }

    @Transactional
    public BigDecimal credit(UUID accountId, BigDecimal amount) {
        return accounts.credit(accountId, amount);
    }

    @Transactional(readOnly = true)
    public AccountsModel accountOf(UUID userId, String currencyCode) {
        return accounts.getAccountByUserIdAndCurrencyCode(userId, currencyCode).orElseThrow(() -> new ResourceNotFoundException("Account not found."));
    }

    @Transactional(readOnly = true)
    public AccountsModel accountOf(UUID userId, String currencyCode, String zentag) {
        return accounts.getAccountByUserIdAndCurrencyCodeAndZentag(userId, currencyCode, zentag).orElseThrow(() -> new ResourceNotFoundException("Account not found."));
    }

    @Transactional(readOnly = true)
    public boolean isAccountActive(Datatypes.AccountStatus status) {
        return status.equals(Datatypes.AccountStatus.ACTIVE);
    }

    public void checkEnoughBalance(BigDecimal balance, BigDecimal amount) {
        if (balance.compareTo(amount) < 0) {
            throw new RuntimeException("Insufficiency funds.");
        }
    }

    @Transactional(readOnly = true)
    public AccountsModel requireAccount(UUID userId, String currencyCode) {
        return null;
    }

    @Transactional(readOnly = true)
    public void requireActive(AccountsModel account) {
        // Implementation would check if account is active
    }
}