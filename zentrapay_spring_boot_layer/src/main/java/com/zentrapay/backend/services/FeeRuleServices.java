package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.FeeRuleModel;
import com.zentrapay.backend.repository.FeeRuleRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// Comment: Calculates exact BigDecimal transaction fees from active fee_rules
@Service
@RequiredArgsConstructor
public class FeeRuleServices {

    private final FeeRuleRepository feeRuleRepository;

    public FeeRuleModel getFeeFor(
            Datatypes.TransactionType type,
            FeeRuleModel.Channel channel,
            String sourceCurrency,
            String targetCurrency
    ) {
        return feeRuleRepository
                .getFeeRuleByTransactionTypeAndChannelAndSourceCurrencyAndTargetCurrency(
                        type,
                        channel,
                        sourceCurrency,
                        targetCurrency)
                .orElseThrow(() -> new IllegalStateException(
                        "No active fee rule for " + type + " on " + channel));
    }

}