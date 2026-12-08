package com.zentrapay.backend.dto.transaction;


import com.zentrapay.backend.services.common.Datatypes;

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