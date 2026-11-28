package com.zentrapay.backend.dto.payment;


import com.zentrapay.backend.service.common.Datatypes;

import java.util.UUID;

public record AccountDetailsDTO(
        UUID accountId,
        String accountName,
        String zentag,
        String currencyCode,
        Datatypes.AccountTypes type,
        String phoneNumber,
        Datatypes.AccountStatus status
) {
}