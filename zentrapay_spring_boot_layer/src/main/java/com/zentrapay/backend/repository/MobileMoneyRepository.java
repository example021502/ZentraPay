package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

// One row per network per gateway: the code is what that gateway calls the network
public interface MobileMoneyRepository extends JpaRepository<MobileMoneyProvidersModel, UUID> {

    Optional<MobileMoneyProvidersModel> findFirstByCodeIgnoreCaseAndCountryCodeIgnoreCase(String code, String countryCode);

    Optional<MobileMoneyProvidersModel> findFirstByGatewayIdAndCountryCodeIgnoreCaseAndNameIgnoreCase(
            UUID gatewayId, String countryCode, String name);

    List<MobileMoneyProvidersModel> findByGatewayIdAndCountryCodeIgnoreCase(UUID gatewayId, String countryCode);

    List<MobileMoneyProvidersModel> findByCountryCodeIgnoreCaseAndActiveTrueOrderByName(String countryCode);

    List<MobileMoneyProvidersModel> findByCountryCodeNotIgnoreCaseAndActiveTrueOrderByName(String countryCode);
}
