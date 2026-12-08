package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.FxRatesModel;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface ExchangeRatesRepository extends JpaRepository<FxRatesModel, UUID> {

    // Latest published rate for a direct pair.
    Optional<FxRatesModel> findFirstByBaseCurrencyCodeIgnoreCaseAndQuoteCurrencyCodeIgnoreCaseOrderByEffectiveAtDesc(
            String baseCurrencyCode, String quoteCurrencyCode);

    // All latest rows involving one side — used for USD triangulation lookups.
    @Query("SELECT r FROM FxRatesModel r " +
            "WHERE LOWER(r.baseCurrencyCode) = :base AND LOWER(r.quoteCurrencyCode) = :quote " +
            "AND r.effectiveAt = (SELECT MAX(r2.effectiveAt) FROM FxRatesModel r2 " +
            "WHERE LOWER(r2.baseCurrencyCode) = :base AND LOWER(r2.quoteCurrencyCode) = :quote)")
    Optional<FxRatesModel> findLatest(@Param("base") String baseCurrencyCode,
                                      @Param("quote") String quoteCurrencyCode);
}