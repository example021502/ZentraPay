package com.zentrapay.backend.service.schedule.mapper;

import java.math.BigDecimal;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.service.common.CurrencyUtil;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.dto.schedules.OnafriqBankResponseDTO;
import org.springframework.stereotype.Component;
import java.util.Collections;
import java.util.List;

@Component
public class OnafriqBankMapper implements BankMapper<OnafriqBankResponseDTO> {

    @Override
    public List<BanksModel> mapToEntities(OnafriqBankResponseDTO response, String countryCode) {
        if (response == null || response.results() == null) {
            return Collections.emptyList();
        }

        return response.results().stream()
                .filter(item -> item.bank_code() != null && !item.bank_code().isBlank() && item.bankName() != null)
                .map(item -> {
            BanksModel bank = new BanksModel();
            bank.setName(item.bankName());
            bank.setGateway(Datatypes.Gateway.ONAFRIQ);
            bank.setCode(item.bank_code());
            bank.setSwiftBic(item.bic());
            bank.setCountryCode(countryCode);
            bank.setCurrencyCode(item.currencyCode() == null || item.currencyCode().isBlank()
                    ? CurrencyUtil.getCurrencyCode(countryCode) : item.currencyCode());
            bank.setIban(item.iban());
            bank.setMaxDailyValue(amount(item.maxDailyValue()));
            bank.setMaxMonthlyValue(amount(item.maxMonthlyValue()));
            bank.setMaxTxnLimit(amount(item.maxPerTxLimit()));
            bank.setMinTxnLimit(amount(item.minPerTxLimit()));
            bank.setMaxWeeklyValue(amount(item.maxWeeklyValue()));
            bank.setActive(Datatypes.AccountStatus.ACTIVE);
            return bank;
        }).toList();
    }

    // Limits arrive as text; anything that is not a number means "no limit given"
    private static BigDecimal amount(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        try {
            return new BigDecimal(value.trim());
        } catch (NumberFormatException notANumber) {
            return null;
        }
    }
}
