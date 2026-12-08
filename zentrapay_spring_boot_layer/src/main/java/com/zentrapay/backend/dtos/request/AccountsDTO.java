package com.zentrapay.backend.dto.request.bank;

import com.zentrapay.backend.entity.BanksModel;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class AccountsDTO {
    private UUID id;
    private String code;
    private String name;
    private String gateway;
    private String iban;
    private String currencyCode;
    private Boolean payWithBank;
    private String swiftBic;
    private String countryCode;
    private String country;
    private Boolean active;
    private java.time.LocalDateTime createdAt;
    private java.time.LocalDateTime updatedAt;
    private BigDecimal maxDailyValue;
    private BigDecimal maxMonthlyValue;
    private BigDecimal minTxnLimit;
    private BigDecimal maxTxnLimit;
    private BigDecimal maxWeeklyValue;
}