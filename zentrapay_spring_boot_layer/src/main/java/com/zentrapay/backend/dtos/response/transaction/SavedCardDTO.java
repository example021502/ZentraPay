package com.zentrapay.backend.dto.response.transaction;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class SavedCardDTO {
    private UUID cardId;
    private String cardBrand;
    private String cardLastFour;
    private Boolean isDefault;
    private String expiryDate;
}