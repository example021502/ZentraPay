package com.zentrapay.backend.dto.response.transaction;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class CheckoutResponseDTO {
    private String gateway; // paystack or flutterwave
    private String accessCode;
    private String reference;
    private String domain;
    private String amount;
    private String currency;
    private Boolean saveCard;
}