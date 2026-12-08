package com.zentrapay.backend.services.bank;

import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.PaymentChannel;
import com.zentrapay.backend.repository.BanksRepository;
import com.zentrapay.backend.repository.PaymentChannelRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.Optional;
import java.util.UUID;

// Finds a bank in our directory and translates it into each gateway's own bank code
@Service
@RequiredArgsConstructor
public class BankCatalogService {

    private final BanksRepository banksRepository;
    private final PaymentChannelRepository paymentChannelRepository;

    public Optional<BanksModel> findBank(UUID bankId, String code, String countryCode) {
        if (bankId != null) {
            Optional<BanksModel> byId = banksRepository.findById(bankId)
                    .filter(b -> countryCode == null || countryCode.equalsIgnoreCase(b.getCountryCode()));
            if (byId.isPresent()) {
                return byId;
            }
        }
        if (code == null || code.isBlank() || countryCode == null) {
            return Optional.empty();
        }
        Optional<BanksModel> byCode =
                banksRepository.findFirstByCodeIgnoreCaseAndCountryCodeIgnoreCase(code.trim(), countryCode);
        if (byCode.isPresent()) {
            return byCode;
        }
        Optional<PaymentChannel> channel = paymentChannelRepository
                .findFirstByChannelCodeIgnoreCaseAndCountryCodeIgnoreCase(code.trim(), countryCode);
        return channel.flatMap(c -> banksRepository.findFirstByGatewayAndCountryCodeIgnoreCaseAndNameIgnoreCase(
                c.getGateway(), c.getCountryCode(), c.getChannelName()));
    }

    // The code this gateway uses for the bank, or null if the gateway does not list it
    public String codeOnGateway(BanksModel bank, Datatypes.Gateway gateway, String countryCode) {
        if (gateway == bank.getGateway()) {
            return bank.getCode();
        }
        return banksRepository
                .findFirstByGatewayAndCountryCodeIgnoreCaseAndNameIgnoreCase(gateway, countryCode, bank.getName())
                .map(BanksModel::getCode)
                .orElse(null);
    }
}
