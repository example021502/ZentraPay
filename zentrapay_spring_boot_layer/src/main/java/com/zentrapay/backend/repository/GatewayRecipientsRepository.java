package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.GatewayRecipientsModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface GatewayRecipientsRepository extends JpaRepository<GatewayRecipientsModel, UUID> {

    // A recipient code only exists on the gateway that created it, so the gateway is part of the lookup
    Optional<GatewayRecipientsModel> getRecipientByPayoutTypeAndInstitutionNameIgnoreCaseAndAccountIdentifierIgnoreCaseAndAccountNameIgnoreCaseAndCurrencyCodeIgnoreCase(
            Datatypes.PayoutType payoutType,
            String institutionName,
            String accountIdentifier,
            String accountName,
            String currencyCode
    );
}
