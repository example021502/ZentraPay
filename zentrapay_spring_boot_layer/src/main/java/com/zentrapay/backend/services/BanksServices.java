// Comment: Service managing linked user bank accounts, primary account selection, and unlinking
package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.gateway.FlutterwaveBanksResponseDTO;
import com.zentrapay.backend.dto.gateway.PaystackBanksResponseDTO;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.repository.BanksRepository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.gateway.FlutterwaveServices;
import com.zentrapay.backend.services.gateway.PaystackServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Optional;

@Slf4j
@Service
@RequiredArgsConstructor
public class BanksServices {
    private final BanksRepository banks;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;

    @Transactional(readOnly = true)
    public BanksModel bankFor(
            String bankCode,
            String bankName,
            String countryCode,
            String countryName
    ) {
        return banks.getBankByCodeAndNameIgnoreCase(bankCode, bankName)
                .orElseGet(() -> {
                    PaystackBanksResponseDTO ps_res = paystackServices.resolveBanksFor(countryName);
                    // Comment: Finds the first bank entry matching bankCode, ignoring case and whitespace
                    Optional<PaystackBanksResponseDTO.ResolveData> ps_b = ps_res.data().stream()
                            .filter(item -> item.code() != null && item.code().trim().equalsIgnoreCase(bankCode.trim()))
                            .findFirst();
                    if (ps_b.isPresent()) {
                        return newBank(
                                ps_b.get().code(),
                                ps_b.get().name(),
                                Datatypes.Gateway.PAYSTACK,
                                ps_b.get().iban(),
                                ps_b.get().currency(),
                                ps_b.get().payWithBank(),
                                ps_b.get().routingNumber(),
                                ps_b.get().type(),
                                ps_b.get().active(),
                                ps_b.get().maxDailyLimit(),
                                ps_b.get().maxWeeklyLimit(),
                                ps_b.get().maxMonthlyLimit(),
                                ps_b.get().minTxnLimit(),
                                ps_b.get().minTxnLimit()
                        );
                    } else {
                        FlutterwaveBanksResponseDTO fw_res = flutterwaveServices.resolveBanksFor(countryCode);
                        Optional<PaystackBanksResponseDTO.ResolveData> fw_b = ps_res.data().stream()
                                .filter(item -> item.code() != null && item.code().trim().equalsIgnoreCase(bankCode.trim()))
                                .findFirst();
                        if (fw_b.isPresent()) {
                            return newBank(
                                    fw_b.get().code(),
                                    fw_b.get().name(),
                                    Datatypes.Gateway.PAYSTACK,
                                    fw_b.get().iban(),
                                    fw_b.get().currency(),
                                    fw_b.get().payWithBank(),
                                    fw_b.get().routingNumber(),
                                    fw_b.get().type(),
                                    fw_b.get().active(),
                                    fw_b.get().maxDailyLimit(),
                                    fw_b.get().maxWeeklyLimit(),
                                    fw_b.get().maxMonthlyLimit(),
                                    fw_b.get().minTxnLimit(),
                                    fw_b.get().minTxnLimit()
                            );
                        }
                    }
                    return null;
                });
    }

    @Transactional(readOnly = true)
    public BanksModel newBank(
            String code,
            String name,
            Datatypes.Gateway gateway,
            String iban,
            String currencyCode,
            boolean payWithBank,
            String routingNumber,
            String type,
            boolean active,
            BigDecimal maxDailyLimit,
            BigDecimal maxWeeklyLimit,
            BigDecimal maxMonthlyLimit,
            BigDecimal minTxnLimit,
            BigDecimal maxTxnLimit

    ) {
        BanksModel bank = new BanksModel();
        bank.setCode(code);
        bank.setName(name);
        bank.setGateway(gateway);
        bank.setIban(iban);
        bank.setCurrencyCode(currencyCode);
        bank.setPayWithBank(payWithBank);
        bank.setRoutingNumber(routingNumber);
        bank.setType(type);
        bank.setActive(active);
        bank.setMaxDailyValue(maxDailyLimit);
        bank.setMaxWeeklyValue(maxWeeklyLimit);
        bank.setMaxMonthlyValue(maxMonthlyLimit);
        bank.setMinTxnLimit(minTxnLimit);
        bank.setMaxTxnLimit(maxTxnLimit);
        return banks.save(bank);
    }
}
