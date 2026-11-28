package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.GatewayRecipientsModel;
import com.zentrapay.backend.service.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.Optional;
import java.util.UUID;

/**
 * Data access for {@code gateway_recipients} - payout destinations registered on a gateway.
 */
public interface GatewayRecipientsRepository extends JpaRepository<GatewayRecipientsModel, Long> {

    /**
     * The recipient already registered on this gateway for exactly this destination, if any.
     */
    Optional<GatewayRecipientsModel> findRecipientByAccountNameAndAccountIdentifierAndChannelCodeAndCurrencyCodeAndInstitutionName(
            String accountName,
            String accountIdentifier,
            String channelCode,
            String currencyCode,
            String institutionName
    );
}

