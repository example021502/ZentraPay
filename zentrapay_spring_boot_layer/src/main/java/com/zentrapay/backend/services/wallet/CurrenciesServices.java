package com.zentrapay.backend.services.wallet;

import com.zentrapay.backend.dto.accounts.WalletResponseDTOs;
import com.zentrapay.backend.entity.CurrenciesModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.CurrenciesRepository;
import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class CurrenciesServices {

    private final CurrenciesRepository currencies;

    @Transactional
    public List<WalletResponseDTOs.Currency> getCurrencies(UUID userId) {
        Utils.checkUserExistenceByUserId(userId);
        return currencies.getCurrenciesByActiveTrue().stream().map(this::toDTO).toList();
    }

    private WalletResponseDTOs.Currency toDTO(CurrenciesModel c) {
        return new WalletResponseDTOs.Currency(
                c.getCode(),
                c.getCurrencyName()
        );
    }

    /// GETTING AN ACCOUNT BY USER ID AND CURRENCY CODE
    @Transactional(readOnly = true)
    public CurrenciesModel currencyFor(String currencyCode) {
        return currencies.getCurrencyByCodeIgnoreCase(currencyCode)
                .orElseThrow(() -> new ResourceNotFoundException("Account not supported."));
    }


}
