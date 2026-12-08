package com.zentrapay.backend.services.mobilemoney;

import com.zentrapay.backend.entity.GatewayModel;
import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import com.zentrapay.backend.repository.GatewayRepository;
import com.zentrapay.backend.repository.MobileMoneyRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.Optional;
import java.util.UUID;

// Finds a mobile money network and translates it into each gateway's own network code
@Service
@RequiredArgsConstructor
public class MobileMoneyCatalogService {

    private final MobileMoneyRepository mobileMoneyRepository;
    private final GatewayRepository gatewayRepository;

    public Optional<MobileMoneyProvidersModel> findProvider(UUID providerId, String code, String countryCode) {
        if (providerId != null) {
            Optional<MobileMoneyProvidersModel> byId = mobileMoneyRepository.findById(providerId)
                    .filter(p -> countryCode == null || countryCode.equalsIgnoreCase(p.getCountryCode()));
            if (byId.isPresent()) {
                return byId;
            }
        }
        if (code == null || code.isBlank() || countryCode == null || countryCode.isBlank()) {
            return Optional.empty();
        }
        return mobileMoneyRepository.findFirstByCodeIgnoreCaseAndCountryCodeIgnoreCase(code.trim(), countryCode.trim());
    }

    // The code this gateway uses for the network, or null if the gateway does not list it
    public String codeOnGateway(MobileMoneyProvidersModel provider, Datatypes.Gateway gateway) {
        // A row that names no gateway uses one code everywhere
        if (provider.getGatewayId() == null) {
            return provider.getCode();
        }
        UUID gatewayId = gatewayRepository.findByNameIgnoreCase(gateway.name())
                .map(GatewayModel::getId)
                .orElse(null);
        if (gatewayId == null) {
            return null;
        }
        if (gatewayId.equals(provider.getGatewayId())) {
            return provider.getCode();
        }
        return mobileMoneyRepository
                .findFirstByGatewayIdAndCountryCodeIgnoreCaseAndNameIgnoreCase(
                        gatewayId, provider.getCountryCode(), provider.getName())
                .map(MobileMoneyProvidersModel::getCode)
                .orElse(null);
    }
}
