package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.AccountsLimitModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface AccountsLimitRepository extends JpaRepository<AccountsLimitModel, UUID> {

    Optional<AccountsLimitModel> findByKycTierAndCurrencyCodeIgnoreCase(short kycTier, String currencyCode);
}
