package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.CryptoAccountsModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface CryptoAccountsRepository extends JpaRepository<CryptoAccountsModel, UUID> {
    /// GETTING ALL CRYPTO ACCOUNTS BY USER ID....
    List<CryptoAccountsModel> getAllByUserId(UUID userID);

    Optional<CryptoAccountsModel> findByUserIdAndCurrencyCodeIgnoreCase(UUID userID, String currencyCode);

    boolean existsByUserIdAndStatus(UUID userId, Datatypes.AccountStatus status);
}
