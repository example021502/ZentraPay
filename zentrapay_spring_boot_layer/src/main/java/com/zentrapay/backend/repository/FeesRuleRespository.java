package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.FeeRuleModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

public interface FeesRuleRespository extends JpaRepository<FeeRuleModel, UUID> {
    // Comment: Matches the active fee rule whose min/max amount bracket covers the transfer amount
    @Query("""
            SELECT f
            FROM FeeRuleModel f
            WHERE f.transactionType = :transactionType
              AND f.channel = :channel
              AND f.sourceCurrency = :sourceCurrency
              AND f.targetCurrency = :targetCurrency
              AND f.active = true
              AND :amount >= f.minAmount
              AND (f.maxAmount IS NULL OR :amount <= f.maxAmount)
            ORDER BY f.minAmount DESC
            """)
    List<FeeRuleModel> findMatchingRules(
            @Param("transactionType") Datatypes.TransactionType transactionType,
            @Param("channel") FeeRuleModel.Channel channel,
            @Param("sourceCurrency") String sourceCurrency,
            @Param("targetCurrency") String targetCurrency,
            @Param("amount") BigDecimal amount
    );
}
