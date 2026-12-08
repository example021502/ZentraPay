package com.zentrapay.backend.dto.request.transaction;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class TopupRequestDTO {
    private BigDecimal amount;
    private String currencyCode;
    private Boolean saveCard;
    private ChargeCardRequest chargeCardRequest;
}

@Data
@AllArgsConstructor
@NoArgsConstructor
public class ChargeCardRequest {
    private UUID cardId;
    private BigDecimal amount;
    private String currencyCode;
    private String pin;
}