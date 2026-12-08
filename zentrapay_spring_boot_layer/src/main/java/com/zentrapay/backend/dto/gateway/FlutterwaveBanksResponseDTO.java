package com.zentrapay.backend.dto.gateway;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

import java.math.BigDecimal;
import java.util.List;

/**
 * Wire response for Paystack GET /bank/resolve.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record FlutterwaveBanksResponseDTO(
        String status,
        String message,
        List<ResolveData> data
) {
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record ResolveData(
            String name,
            String code,
            String iban,
            @JsonProperty("routing_number") String routingNumber,
            @JsonProperty("pay_with_bank") Boolean payWithBank,
            Boolean active,
            String country,
            String currency,
            String type,
            @JsonProperty("max_daily_limit") BigDecimal maxDailyLimit,
            @JsonProperty("max_weekly_limit") BigDecimal maxWeeklyLimit,
            @JsonProperty("max_monthly_limit") BigDecimal maxMonthlyLimit,
            @JsonProperty("min_txn_limit") BigDecimal minTxnLimit,
            @JsonProperty("max_txn_limit") BigDecimal maxTxnLimit
    ) {
    }
}
