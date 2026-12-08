package com.zentrapay.backend.services.qr;

import com.zentrapay.backend.dto.qr.qrCodeInformationResponseDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.AccountsRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.services.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.services.region.CurrencyCatalog;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

// The details the app puts into the user's own "pay me" QR code
@Service
@RequiredArgsConstructor
public class qrService {

    private final UserRepository userRepository;
    private final AccountsRepository accountsRepository;
    private final CurrenciesServices currenciesServices;

    @Transactional(readOnly = true)
    public qrCodeInformationResponseDTO getInfo(UUID userId) {
        UserModel user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        List<AccountsModel> accounts = accountsRepository.findByUserIdOrderByCreatedAtAsc(userId);
        if (accounts.isEmpty()) {
            throw new ResourceNotFoundException("Account not found");
        }
        // National payments arrive in the home currency, so that account is the one to advertise
        String local = currenciesServices.localCurrency(user.getCountryCode());
        AccountsModel account = accounts.stream()
                .filter(a -> local.equalsIgnoreCase(a.getCurrencyCode()))
                .findFirst()
                .orElse(accounts.get(0));

        String accountName = account.getLabel() == null || account.getLabel().isBlank()
                ? CurrencyCatalog.name(account.getCurrencyCode()) + " account"
                : account.getLabel();
        return new qrCodeInformationResponseDTO(
                user.getPhoneNumber(),
                user.getEmail(),
                account.getZentag(),
                account.getCurrencyCode(),
                accountName,
                user.getFirstName() + " " + user.getLastName()
        );
    }
}
