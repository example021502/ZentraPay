package com.zentrapay.backend.services.DigitalAccounts;

import com.zentrapay.backend.dto.accounts.*;
import com.zentrapay.backend.dto.gateway.NewCryptoAccountResponseDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.CryptoAccountModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.AccountsRepository;
import com.zentrapay.backend.repository.CryptoAccountRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.services.GatewayServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Money;
import com.zentrapay.backend.services.common.Utils;
import com.zentrapay.backend.services.region.CurrencyCatalog;
import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

// A user's money accounts: one per currency
@Slf4j
@Service
@RequiredArgsConstructor
public class AccountsServices {

    private final AccountsRepository accounts;
    private final CryptoAccountRepository cryptoAccountRepository;
    private final UserRepository users;
    private final CurrenciesServices currenciesServices;
    private final CryptoAccountsServices cryptoAccountsServices;
    private final EntityManager entityManager;
    private final GatewayServices gatewayServices;

    @Transactional(readOnly = true)
    public AccountsResponse all(UUID userId) {
        List<FiatAccounts> fiat = accounts.findByUserIdOrderByCreatedAtAsc(userId).stream()
                .map(AccountsServices::toFiatDTO)
                .toList();
        List<CryptoAccounts> crypto = cryptoAccountsServices.getAccount(userId).stream()
                .map(c -> new CryptoAccounts(
                                c.getId(),
                                c.getCurrencyCode(),
                                c.getNetworkName(),
                                c.getAddress(),
                                c.getBalance(),
                                c.isDefault(),
                                c.getStatus(),
                                c.getCreatedAt()
                        )
                )
                .toList();
        return new AccountsResponse(fiat, crypto);
    }

    // Currencies the user can still openFiat an account in
    @Transactional(readOnly = true)
    public List<SupportedCurrencies> getSupportedCurrencies(UUID userId) {
        return currenciesServices.getCurrenciesExcept(accounts.getCurrencyCodesByUserId(userId));
    }

    @Transactional
    public FiatAccounts newFiatAccount(UUID userId, NewFiatAccountRequest req) {
        UserModel user = users.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        String currency = currenciesServices.requireSupportedCurrency(req.currencyCode());
        if (accounts.existsByUserIdAndCurrencyCode(userId, currency)) {
            throw new IllegalArgumentException("You already have a " + currency + " account");
        }
        boolean first = accounts.findByUserIdOrderByCreatedAtAsc(userId).isEmpty();
        return toFiatDTO(openFiat(user, currency, req.accountName().trim(), first));
    }

    @Transactional
    public CryptoAccounts newCryptoAccount(UUID userId, NewCryptoAccountRequest req) {
        UserModel user = users.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        String currency = currenciesServices.requireSupportedCurrency(req.currencyCode());
        if (cryptoAccountRepository.existsByUserIdAndNetworkCodeAndCurrencyCodeIgnoreCase(
                userId,
                req.networkCode(),
                currency
        )) {
            throw new IllegalArgumentException("You already have a " + currency + " crypto account.");
        }
        throw new RuntimeException("Crypto accounts are not supported yet.");
//        return toCryptoDTO(openCrypto(
//                        user.getId(),
//                        req.accountName(),
//                        req.provider(),
//                        response.data().providerWalletId(),
//                        req.networkName(),
//                        req.networkCode(),
//                        req.chainId(),
//                        response.data().address(),
//                        req.currencyCode(),
//                        req.isDefault(),
//                        Datatypes.AccountStatus.valueOf(response.data().status())
//                )
//        );
    }

    // The account every new user starts with, in the national currency of their country
    @Transactional
    public void createDefaultFiatAccount(UserModel user, String currencyCode) {
        String currency = currenciesServices.requireSupportedCurrency(currencyCode);
        accounts.findByUserIdAndCurrencyCode(user.getId(), currency)
                .orElseGet(() -> openFiat(user, currency, defaultLabel(currency), true));
    }

    // Used where the platform itself moves money into a currency the user does not hold yet
    @Transactional
    public AccountsModel getOrCreateAccount(UserModel user, String currencyCode) {
        String currency = currenciesServices.requireSupportedCurrency(currencyCode);
        return accounts.findByUserIdAndCurrencyCode(user.getId(), currency)
                .orElseGet(() -> openFiat(user, currency, defaultLabel(currency), false));
    }

    // --- GETTING THE ACCOUNT BY USER ID AND CURRENCY CODE....
    @Transactional(readOnly = true)
    public AccountsModel accountOf(UUID userId, String currencyCode) {
        return accounts.getAccountByUserIdAndCurrencyCode(userId, currencyCode)
                .orElseThrow(() -> new ResourceNotFoundException("Account not found."));
    }

    // --- CHECK THE USER ACCOUNT ACTIVENESS....
    public boolean checkAccountActiveness(Datatypes.AccountStatus status) {
        return status.equals(Datatypes.AccountStatus.ACTIVE);
    }

    private AccountsModel openFiat(UserModel user, String currency, String label, boolean isDefault) {
        log.info("Opening a {} account for user {}", currency, user.getId());
        AccountsModel account = new AccountsModel();
        account.setUserId(user.getId());
        account.setLabel(label);
        account.setEmail(user.getEmail());
        account.setPhoneNumber(user.getPhoneNumber());
        account.setCurrencyCode(currency);
        account.setZentag(Utils.getZentag(currency, user.getPhoneNumber()));
        account.setDefault(isDefault);
        return accounts.saveAndFlush(account);
    }

    private CryptoAccountModel openCrypto(
            UUID userId,
            String label,
            String provider,
            String providerWalletId,
            String networkName,
            String networkCode,
            String chainId,
            String address,
            String currencyCode,
            boolean isDefault,
            Datatypes.AccountStatus status
    ) {
        log.info("==== saving the new crypto account... ====");
        CryptoAccountModel c = new CryptoAccountModel();
        c.setUserId(userId);
        c.setLabel(label);
        c.setProvider(provider);
        c.setProviderWalletId(providerWalletId);
        c.setNetworkName(networkName);
        c.setNetworkCode(networkCode);
        c.setChainId(chainId);
        c.setAddress(address);
        c.setBalance(BigDecimal.ZERO);
        c.setCurrencyCode(currencyCode);
        c.setDefault(isDefault);
        c.setStatus(status);

        return cryptoAccountRepository.saveAndFlush(c);
    }

    private static String defaultLabel(String currency) {
        return CurrencyCatalog.name(currency) + " account";
    }

    @Transactional(readOnly = true)
    public boolean accountExists(UUID userId, String currencyCode) {
        return accounts.existsByUserIdAndCurrencyCode(userId, Money.code(currencyCode));
    }

    public Optional<AccountsModel> findAccount(UUID userId, String currencyCode) {
        return accounts.findByUserIdAndCurrencyCode(userId, Money.code(currencyCode));
    }

    public Optional<AccountsModel> findByZentag(String zentag) {
        return zentag == null || zentag.isBlank() ? Optional.empty() : accounts.findByZentagIgnoreCase(zentag.trim());
    }

    public AccountsModel requireAccount(UUID userId, String currencyCode) {
        String currency = Money.code(currencyCode);
        return accounts.findByUserIdAndCurrencyCode(userId, currency)
                .orElseThrow(() -> new IllegalArgumentException(
                        "You don't have a " + currency + " account yet. Create it first."));
    }

    // An account the user may use right now
    public AccountsModel requireActiveAccount(UUID userId, String currencyCode) {
        AccountsModel account = requireAccount(userId, currencyCode);
        requireActive(account);
        return account;
    }

    public void requireActive(AccountsModel account) {
        Datatypes.AccountStatus state = account.getStatus();
        if (state != Datatypes.AccountStatus.ACTIVE) {
            throw new IllegalArgumentException("Your " + account.getCurrencyCode() + " account is "
                    + state.name().toLowerCase() + ". Please contact support.");
        }
    }

    // Early, friendly balance check. The binding check happens again under the row lock in debit()
    public void checkBalance(UUID userId, String currencyCode, BigDecimal amount) {
        AccountsModel account = requireActiveAccount(userId, currencyCode);
        if (account.getBalance().compareTo(amount) < 0) {
            throw new RuntimeException("Your " + account.getCurrencyCode() + " account has insufficient funds to complete this operation.");
        }
    }

    // Locks the account row until the surrounding transaction ends and re-reads its current balance
    @Transactional(propagation = Propagation.MANDATORY)
    public AccountsModel lock(UUID accountId) {
        AccountsModel account = accounts.findByIdForUpdate(accountId)
                .orElseThrow(() -> new ResourceNotFoundException("Account not found"));
        entityManager.refresh(account);
        return account;
    }

    // Comment: Performs an atomic conditional balance debit without a prior SELECT ... FOR UPDATE lock
    @Transactional(propagation = Propagation.MANDATORY)
    public BigDecimal debit(UUID accountId, BigDecimal amount) {
        if (accountId == null) {
            throw new IllegalArgumentException("Account ID is required.");
        }
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Debit amount must be positive.");
        }

        return accounts.debit(accountId, amount);
    }

    // Comment: Performs an atomic conditional balance debit without a prior SELECT ... FOR UPDATE lock
    @Transactional(propagation = Propagation.MANDATORY)
    public BigDecimal credit(UUID accountId, BigDecimal amount) {
        if (accountId == null) {
            throw new IllegalArgumentException("Account ID is required.");
        }
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Debit amount must be positive.");
        }

        return accounts.credit(accountId, amount);
    }


    private static FiatAccounts toFiatDTO(AccountsModel a) {
        return new FiatAccounts(
                a.getId(),
                a.getZentag(),
                a.getCurrencyCode(),
                a.getStatus(),
                a.getPhoneNumber(),
                a.getLabel(),
                a.getBalance(),
                a.isDefault(),
                a.getCreatedAt());
    }

    private static CryptoAccounts toCryptoDTO(CryptoAccountModel a) {
        return new CryptoAccounts(
                a.getId(),
                a.getLabel(),
                a.getCurrencyCode(),
                a.getNetworkName(),
                a.getBalance(),
                a.isDefault(),
                a.getStatus(),
                a.getCreatedAt());
    }
}
