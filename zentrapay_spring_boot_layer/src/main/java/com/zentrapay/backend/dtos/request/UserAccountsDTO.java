package com.zentrapay.backend.dto.request.bank;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class UserAccountsDTO {
    private UUID id;
    private UUID userId;
    private BigDecimal balance;
    private UUID bankId;
    private String lastDigits;
    private String connectionStatus;
    private String connectionId;
    private java.time.LocalDateTime linkedAt;
    private java.time.LocalDateTime updatedAt;
    private String institutionName;
    private String institutionId;
    private String countryCode;
    private String currencyCode;
    private String linkLabel;
    private Boolean primary;
}