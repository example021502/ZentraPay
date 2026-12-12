package com.zentrapay.backend.services.wallet;

import com.zentrapay.backend.entity.LedgerEntryModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.LedgerEntryRepository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Locale;
import java.util.UUID;

// Accounts: registration, sign in, and the user's own information
@Slf4j
@Service
@RequiredArgsConstructor
public class LedgerOperations {

    private final LedgerEntryRepository ledger;

    /// ======= DEBITING OPERATION ================
    public void newRecord(TransactionModel txn, Datatypes.LedgerEntryType type, BigDecimal runningBalance) {
        LedgerEntryModel l = new LedgerEntryModel();
        l.setTransactionId(txn.getId());
        l.setEntryId(type + "_" + txn.getEntryId());
        l.setAccountReference(txn.getSourceIdentifier());
        l.setType(type);
        l.setAmount(txn.getSourceAmount());
        l.setRunningBalance(runningBalance);
        l.setCurrencyCode(txn.getSourceCurrencyCode());
        l.setNarration(txn.getPurpose());
        ledger.save(l);
    }


}
