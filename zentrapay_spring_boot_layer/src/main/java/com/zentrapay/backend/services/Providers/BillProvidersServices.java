package com.zentrapay.backend.services.Providers;

import com.zentrapay.backend.dto.user.UsersResponseDTOs;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.BillProviderModel;
import com.zentrapay.backend.repository.BanksRepository;
import com.zentrapay.backend.repository.BillProvidersRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;


// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class BillProvidersServices {

    private final BillProvidersRepository billProviders;


    /// ========================================================
    /// ------------ SEARCHING BANKS
    /// ========================================================
    @Transactional(readOnly = true)
    public List<UsersResponseDTOs.Provider> searchBillProviders(String query, boolean domestic, String countryCode) {
        return billProviders.searchBanksByQuery(
                        query,
                        domestic,
                        countryCode
                ).stream()
                .map(this::toProvider).toList();
    }

    /// ========================================================
    /// ------------ MAPPING TO BANK DTO
    /// ========================================================
    private UsersResponseDTOs.Provider toProvider(BillProviderModel b) {
        return new UsersResponseDTOs.Provider(
                b.getName(),
                b.getCode(),
                b.getCountryCode(),
                b.getLogoUrl(),
                "BILL_PROVIDER"
        );
    }

}
