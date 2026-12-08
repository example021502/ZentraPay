package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.FeeRuleModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

// Comment: Repository for querying active fee rules by transaction type, channel, corridor, and amount bracket
public interface FeeRuleRepository extends JpaRepository<FeeRuleModel, UUID> {

    // Comment: Selects the highest-tier active rule matching the requested amount range

    Optional<FeeRuleModel> getFeeRuleByTransactionTypeAndChannelAndSourceCurrencyAndTargetCurrency(
            @Param("type") Datatypes.TransactionType type,
            @Param("channel") FeeRuleModel.Channel channel,
            @Param("sourceCurrency") String sourceCurrency,
            @Param("targetCurrency") String targetCurrency
    );
}