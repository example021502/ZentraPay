package com.zentrapay.backend.services.Providers;

import com.zentrapay.backend.dto.user.UsersResponseDTOs;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import com.zentrapay.backend.repository.BanksRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;


// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class BanksServices {

    private final BanksRepository banks;


    /// ========================================================
    /// ------------ SEARCHING BANKS
    /// ========================================================
    @Transactional(readOnly = true)
    public List<UsersResponseDTOs.Provider> searchBanks(String query, boolean domestic, String countryCode) {
        return banks.searchBanksByQuery(
                        query,
                        domestic,
                        countryCode
                ).stream()
                .map(this::toBankDTO).toList();
    }

    /// ========================================================
    /// ------------ MAPPING TO BANK DTO
    /// ========================================================
    private UsersResponseDTOs.Provider toBankDTO(BanksModel b) {
        return new UsersResponseDTOs.Provider(
                b.getName(),
                b.getCode(),
                b.getCountryCode(),
                null,
                "BANK"
        );
    }

}
