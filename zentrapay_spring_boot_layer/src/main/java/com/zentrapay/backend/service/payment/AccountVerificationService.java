package com.zentrapay.backend.service.payment;

import com.zentrapay.backend.dto.gateway.GatewayAccountResult;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.service.bank.BankCatalogService;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.gateway.FlutterwaveServices;
import com.zentrapay.backend.service.gateway.GatewayServices;
import com.zentrapay.backend.service.gateway.PaystackServices;
import com.zentrapay.backend.service.mobilemoney.MobileMoneyCatalogService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.Optional;
import java.util.UUID;

// Asks who owns an account before money is sent to it: Paystack first, then Flutterwave
@Slf4j
@Service
@RequiredArgsConstructor
public class AccountVerificationService {

    public record Verified(String accountName, String accountNumber, String destinationName, UUID gatewayId) {
    }

    private final GatewayServices gatewayServices;
    private final BankCatalogService bankCatalogService;
    private final MobileMoneyCatalogService mobileMoneyCatalogService;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;

    public Verified verifyBank(UUID bankId, String bankCode, String accountNumber, String countryCode) {
        BanksModel bank = bankCatalogService.findBank(bankId, bankCode, countryCode)
                .orElseThrow(() -> new IllegalArgumentException("This bank is not supported for transfers right now"));
        if (bank.getActive() != Datatypes.AccountStatus.ACTIVE) {
            throw new IllegalArgumentException(bank.getName() + " is not available for transfers right now");
        }
        for (Datatypes.Gateway gateway : gatewayServices.nationalGateways()) {
            String code = bankCatalogService.codeOnGateway(bank, gateway, countryCode);
            if (code == null) {
                continue;
            }
            try {
                GatewayAccountResult result = resolveOn(gateway, accountNumber, code);
                log.info("Account check: {} confirmed {} / {}", gateway, bank.getName(),
                        DestinationTokenService.mask(accountNumber));
                return new Verified(result.accountName(), accountNumber, bank.getName(), gatewayServices.idOf(gateway));
            } catch (PaymentGatewayException e) {
                log.warn("Account check: {} could not confirm {} / {}: {}", gateway, bank.getName(),
                        DestinationTokenService.mask(accountNumber), e.getMessage());
            }
        }
        throw new PaymentGatewayException("We could not confirm this account. Please check the account number and the bank.");
    }

    // Empty when no gateway can name the wallet owner: many networks do not support that lookup
    public Optional<Verified> verifyMobileMoney(UUID providerId, String providerCode, String phoneNumber, String countryCode) {
        MobileMoneyProvidersModel network = findNetwork(providerId, providerCode, countryCode);
        for (Datatypes.Gateway gateway : gatewayServices.nationalGateways()) {
            String code = mobileMoneyCatalogService.codeOnGateway(network, gateway);
            if (code == null) {
                continue;
            }
            try {
                GatewayAccountResult result = resolveOn(gateway, phoneNumber, code);
                log.info("Wallet check: {} confirmed {} / {}", gateway, network.getName(),
                        DestinationTokenService.mask(phoneNumber));
                return Optional.of(new Verified(result.accountName(), phoneNumber, network.getName(),
                        gatewayServices.idOf(gateway)));
            } catch (PaymentGatewayException e) {
                log.info("Wallet check: {} has no name for {} / {}: {}", gateway, network.getName(),
                        DestinationTokenService.mask(phoneNumber), e.getMessage());
            }
        }
        return Optional.empty();
    }

    /**
     * The bank, when neither Paystack nor Flutterwave lists it, so nobody can look the account holder's name up
     * (a bank abroad that is only reached through Onafriq). Empty for every other bank.
     */
    public Optional<BanksModel> bankWithoutNameLookup(UUID bankId, String bankCode, String countryCode) {
        return bankCatalogService.findBank(bankId, bankCode, countryCode)
                .filter(bank -> bank.getActive() == Datatypes.AccountStatus.ACTIVE)
                .filter(bank -> gatewayServices.nationalGateways().stream()
                        .noneMatch(g -> bankCatalogService.codeOnGateway(bank, g, countryCode) != null));
    }

    public MobileMoneyProvidersModel findNetwork(UUID providerId, String providerCode, String countryCode) {
        MobileMoneyProvidersModel network = mobileMoneyCatalogService.findProvider(providerId, providerCode, countryCode)
                .orElseThrow(() -> new IllegalArgumentException(
                        "This mobile money network is not supported for transfers right now"));
        if (!Boolean.TRUE.equals(network.getActive())) {
            throw new IllegalArgumentException(network.getName() + " is not available for transfers right now");
        }
        return network;
    }

    private GatewayAccountResult resolveOn(Datatypes.Gateway gateway, String accountNumber, String code) {
        return switch (gateway) {
            case PAYSTACK -> paystackServices.resolveAccount(accountNumber, code);
            case FLUTTERWAVE -> flutterwaveServices.resolveAccount(accountNumber, code);
            case ONAFRIQ -> throw new PaymentGatewayException("Onafriq cannot look up account names");
        };
    }
}
