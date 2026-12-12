package com.zentrapay.backend.services.Providers;

import com.zentrapay.backend.dto.user.UsersResponseDTOs;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import com.zentrapay.backend.repository.MobileMoneyProviderRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;


// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class MobileMoneyProvidersServices {

    private final MobileMoneyProviderRepository momos;

    /// ========================================================
    /// ------------ SEARCHING BANKS
    /// ========================================================
    @Transactional(readOnly = true)
    public List<UsersResponseDTOs.Provider> searchMobileMoneyProvider(String query, boolean domestic, String countryCode) {
        return momos.searchProviderByQuery(
                        query,
                        domestic,
                        countryCode
                ).stream()
                .map(this::toProviderDTO).toList();
    }

    /// ========================================================
    /// ------------ MAPPING MOMO PROVIDER TO DTO
    /// ========================================================
    private UsersResponseDTOs.Provider toProviderDTO(MobileMoneyProvidersModel b) {
        return new UsersResponseDTOs.Provider(
                b.getName(),
                b.getCode(),
                b.getCountryCode(),
                b.getLogoUrl(),
                "BANK"
        );
    }

}
