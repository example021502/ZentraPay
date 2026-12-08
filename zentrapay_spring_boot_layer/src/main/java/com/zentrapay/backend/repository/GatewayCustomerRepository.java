package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.GatewayCustomerModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface GatewayCustomerRepository extends JpaRepository<GatewayCustomerModel, UUID> {

    Optional<GatewayCustomerModel> getCustomerByUserIdAndEmailIgnoreCaseAndGateway(UUID userId, String email, Datatypes.Gateway gateway);
}
