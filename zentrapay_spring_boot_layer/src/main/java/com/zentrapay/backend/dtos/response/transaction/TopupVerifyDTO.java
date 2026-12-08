package com.zentrapay.backend.dto.response.transaction;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class TopupVerifyDTO {
    private String reference;
    private String status; // SUCCESS, PENDING, FAILED
    private BigDecimal amount;
    private String currencyCode;
}