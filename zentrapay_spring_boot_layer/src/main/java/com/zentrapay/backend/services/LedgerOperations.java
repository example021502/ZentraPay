package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.LedgerEntryModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.BillPaymentRepository;
import com.zentrapay.backend.repository.LedgerEntryRepository;
import com.zentrapay.backend.repository.RemittancesRepository;
import com.zentrapay.backend.services.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Money;
import com.zentrapay.backend.services.common.Utils;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Set;
import java.util.UUID;

/**
 * The only place where balances change. Each public method is one database transaction in which the
 * balance, the transaction row and the ledger entry are written together or not at all.
 * <p>
 * Payments that leave the platform are debited first (debitForPayout), then the gateway is called
 * outside any database transaction, then the result is recorded (markSubmitted / complete / refund).
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class LedgerOperations {

    private final LedgerEntryRepository ledger;


    // DEBITING OPERATION...
    @Transactional
    public void newLedgerRecord(
            UUID txnId,
            String accountReference,
            Datatypes.LedgerEntryType entryType,
            BigDecimal amount,
            BigDecimal runningBalance,
            String currencyCode,
            String narration
    ) {
        LedgerEntryModel l = new LedgerEntryModel();
        l.setTransactionId(txnId);
        l.setAccountReference(accountReference);
        l.setType(entryType);
        l.setAmount(amount);
        l.setRunningBalance(runningBalance);
        l.setCurrencyCode(currencyCode);
        l.setNarration(narration);
        ledger.save(l);
    }
}
