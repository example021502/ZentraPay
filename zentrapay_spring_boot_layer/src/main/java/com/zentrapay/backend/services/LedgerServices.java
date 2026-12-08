package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.LedgerEntryModel;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.UUID;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class LedgerServices {

    @Transactional
    public void saveDebitLeg(
            UUID txnId,
            String accountReference,
            Datatypes.LedgerEntryType entryType,
            BigDecimal amount,
            BigDecimal runningBalance,
            String currencyCode,
            String narration

    ) {
        LedgerEntryModel e = new LedgerEntryModel();
        e.setTransactionId(txnId);
        e.setAccountReference(accountReference);
        e.setType(entryType);
        e.setAmount(amount);
        e.setRunningBalance(runningBalance);
        e.setCurrencyCode(currencyCode);
        e.setNarration(narration);
    }

}
