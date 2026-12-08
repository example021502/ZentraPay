package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.TransactionsFeesModel;
import com.zentrapay.backend.repository.TransactionsFeesRepository;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.UUID;


@Service
@RequiredArgsConstructor
@Slf4j
public class TransactionsFeesServices {

    private final TransactionsFeesRepository transactionsFees;

    @Transactional
    public void newFeeRecord(
            UUID txnId,
            String txnReference,
            String idempotencyKey,
            String senderAccountIdentifier,
            String senderCurrencyCode,
            String senderCountryCode,
            String receiverAccountIdentifier,
            String receiverCurrencyCode,
            String receiverCountryCode,
            Datatypes.PayoutType payoutType,
            String institutionName,
            String institutionCode,
            BigDecimal transferAmount,
            BigDecimal totalFee,
            BigDecimal gatewayFee,
            BigDecimal platformFee,
            BigDecimal grossDebitAmount,
            String payer,
            UUID feeRuleId,
            Datatypes.Gateway gateway,
            String gatewayReference,
            Datatypes.TransactionStatus status
    ) {
        TransactionsFeesModel f = new TransactionsFeesModel();
        f.setTxnId(txnId);
        f.setTxnReference(txnReference);
        f.setIdempotencyKey(idempotencyKey);
        f.setSenderAccountIdentifier(senderAccountIdentifier);
        f.setSenderCurrencyCode(senderCurrencyCode);
        f.setSenderCountryCode(senderCountryCode);
        f.setReceiverAccountIdentifier(receiverAccountIdentifier);
        f.setReceiverCurrencyCode(receiverCurrencyCode);
        f.setReceiverCountryCode(receiverCountryCode);
        f.setPayoutType(payoutType);
        f.setInstitutionName(institutionName);
        f.setInstitutionCode(institutionCode);
        f.setTransferAmount(transferAmount);
        f.setTotalFee(totalFee);
        f.setGatewayFee(gatewayFee);
        f.setPlatformFee(platformFee);
        f.setGrossDebitAmount(grossDebitAmount);
        f.setFeePayer(payer);
        f.setFeeRuleId(feeRuleId);
        f.setGateway(gateway);
        f.setGatewayReference(gatewayReference);
        f.setStatus(status);
        
        f.isUpdated();
        transactionsFees.save(f);

    }


}
