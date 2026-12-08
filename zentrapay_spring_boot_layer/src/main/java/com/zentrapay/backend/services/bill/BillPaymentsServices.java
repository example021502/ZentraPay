package com.zentrapay.backend.services.bill;

import com.zentrapay.backend.entity.BillPaymentModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.repository.BillPaymentRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

// The record kept for every bill payment. Its status follows the transaction (see LedgerOperations)
@Service
@RequiredArgsConstructor
public class BillPaymentsServices {

    private final BillPaymentRepository billPaymentRepository;

    @Transactional
    public BillPaymentModel addNew(TransactionModel txn, UUID providerId, String customerReference) {
        BillPaymentModel p = new BillPaymentModel();
        p.setUserId(txn.getSenderId());
        p.setProviderId(providerId);
        p.setIdempotencyKey(txn.getIdempotencyKey());
        p.setTransactionId(txn.getId());
        p.setCustomerReference(customerReference);
        p.setAmount(txn.getSourceAmount());
        p.setCurrencyCode(txn.getSourceCurrencyCode());
        p.setStatus(txn.getStatus());
        return billPaymentRepository.save(p);
    }

    @Transactional(readOnly = true)
    public Optional<BillPaymentModel> findByTransaction(UUID transactionId) {
        return billPaymentRepository.findByTransactionId(transactionId);
    }

    // The token (e.g. prepaid electricity units) the biller returned
    @Transactional
    public BillPaymentModel saveToken(UUID transactionId, String token) {
        BillPaymentModel p = billPaymentRepository.findByTransactionId(transactionId)
                .orElseThrow(() -> new IllegalStateException("Bill payment record missing"));
        if (token != null && !token.isBlank()) {
            p.setToken(token);
        }
        return billPaymentRepository.save(p);
    }
}
