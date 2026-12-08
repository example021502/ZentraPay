// Comment: Orchestrates customer/recipient resolution and gateway transfers with Paystack-first and Flutterwave failover
package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.gateway.FlutterwaveTransferResponseDTO;
import com.zentrapay.backend.dto.gateway.PaystackTransferResponseDTO;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.repository.CountriesRepository;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.gateway.FlutterwaveServices;
import com.zentrapay.backend.services.gateway.PaystackServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class GatewayServices {

    private final CountriesRepository countries;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;
    private final CountriesServices countriesServices;

    @Transactional
    public TransactionModel payToBank(
            UUID senderId,
            String senderEmail,
            String senderFirstName,
            String senderLastName,
            String senderPhoneNumber,
            String countryCode,
            BanksModel bank,
            String accountName,
            String receiverIdentifier,
            BigDecimal amount,
            String currencyCode,
            String reason,
            String reference,
            TransactionModel txn
    ) {
        if (bank == null) {
            throw new IllegalArgumentException("Bank details are required for bank payout.");
        }
        if (txn == null) {
            throw new IllegalArgumentException("Pending transaction missing.");
        }

        countriesServices.verifyCountry(countryCode);
        GatewayCustomerModel customer = resolveCustomer(
                senderId,
                senderFirstName,
                senderLastName,
                senderEmail,
                senderPhoneNumber
        );

        String railType = resolveRailType(countryCode, Datatypes.PayoutType.BANK);

        GatewayRecipientsModel recipient = resolveRecipient(
                bank.getName(),
                bank.getCode(),
                receiverIdentifier,
                accountName,
                currencyCode,
                railType
        );

        // Comment: Route payout according to the resolved recipient's gateway (Paystack primary, Flutterwave failover)
        if (recipient.getGateway() == Datatypes.Gateway.PAYSTACK) {
            // Comment: Passes reason and idempotency reference into PaystackServices.toBank
            PaystackTransferResponseDTO res = paystackServices.toBank(
                    customer,
                    recipient,
                    amount,
                    currencyCode,
                    reason,
                    reference
            );
            if (res == null || !Boolean.TRUE.equals(res.status()) || res.data() == null) {
                throw new PaymentGatewayException("Paystack transfer failed: "
                        + (res == null ? "no response" : res.message()));
            }

            // Comment: Map/update your TransactionModel here with res.data().transferCode() and PENDING/SUCCESS state
            return buildPendingTransaction(
                    txn,
                    amount,
                    currencyCode,
                    res.data().reference(),
                    res.data().transferCode(),
                    res.data().resolveGatewayStatus(res.data().status()),
                    Datatypes.Gateway.PAYSTACK

            );
        }

        FlutterwaveTransferResponseDTO fwRes = flutterwaveServices.transfer(
                amount,
                currencyCode,
                bank.getCode(),
                receiverIdentifier,
                accountName,
                bank.getName(),
                reason,
                reference
        );
        if (fwRes == null || !"success".equalsIgnoreCase(fwRes.status())) {
            throw new PaymentGatewayException("Flutterwave transfer failed: "
                    + (fwRes == null ? "no response" : fwRes.message()));
        }
        return buildPendingTransaction(
                txn,
                amount,
                currencyCode,
                fwRes.data().reference(),
                "",
                Datatypes.TransactionStatus.valueOf(fwRes.data().status()),
                Datatypes.Gateway.FLUTTERWAVE
        );
    }

    // Comment: Looks up an existing customer record or provisions one on Paystack with Flutterwave failover
    private GatewayCustomerModel resolveCustomer(
            UUID senderId,
            String senderFirstName,
            String senderLastName,
            String senderEmail,
            String senderPhoneNumber
    ) {
        return paystackServices.customerFor(senderId, senderEmail, Datatypes.Gateway.PAYSTACK)
                .or(() -> flutterwaveServices.customerFor(senderId, senderEmail, Datatypes.Gateway.FLUTTERWAVE))
                .orElseGet(() -> {
                    String psCustomerCode = tryCreatePaystackCustomer(senderEmail, senderFirstName, senderLastName, senderPhoneNumber);
                    if (psCustomerCode != null && !psCustomerCode.isBlank()) {
                        return paystackServices.addCustomer(
                                psCustomerCode,
                                senderId,
                                senderFirstName,
                                senderLastName,
                                senderEmail,
                                senderPhoneNumber
                        );
                    }

                    String fwCustomerCode = tryCreateFlutterwaveCustomer(senderEmail, senderFirstName, senderLastName, senderPhoneNumber);
                    if (fwCustomerCode != null && !fwCustomerCode.isBlank()) {
                        return flutterwaveServices.addCustomer(
                                fwCustomerCode,
                                senderId,
                                senderFirstName,
                                senderLastName,
                                senderEmail,
                                senderPhoneNumber
                        );
                    }

                    throw new PaymentGatewayException("Customer resolution failed across gateways.");
                });
    }

    // Comment: Looks up an existing beneficiary or creates one on Paystack with Flutterwave failover
    private GatewayRecipientsModel resolveRecipient(
            String institutionName,
            String institutionCode,
            String accountIdentifier,
            String accountName,
            String currencyCode,
            String railType
    ) {
        return paystackServices.recipientFor(
                        Datatypes.PayoutType.BANK,
                        institutionName,
                        accountIdentifier,
                        accountName,
                        currencyCode
                )
                .or(() -> flutterwaveServices.recipientFor(
                        Datatypes.PayoutType.BANK,
                        institutionName,
                        accountIdentifier,
                        accountName,
                        currencyCode
                ))
                .orElseGet(() -> {
                    String psRecipientCode = tryCreatePaystackRecipient(
                            railType,
                            accountName,
                            accountIdentifier,
                            institutionCode,
                            currencyCode
                    );
                    if (psRecipientCode != null && !psRecipientCode.isBlank()) {
                        return paystackServices.addRecipient(
                                psRecipientCode,
                                Datatypes.PayoutType.BANK,
                                institutionName,
                                institutionCode,
                                railType,
                                currencyCode,
                                accountIdentifier,
                                accountName
                        );
                    }

                    String fwRecipientCode = tryCreateFlutterwaveRecipient(
                            railType,
                            accountName,
                            accountIdentifier,
                            institutionCode,
                            currencyCode
                    );
                    if (fwRecipientCode != null && !fwRecipientCode.isBlank()) {
                        return flutterwaveServices.addRecipient(
                                fwRecipientCode,
                                Datatypes.PayoutType.BANK,
                                institutionName,
                                institutionCode,
                                railType,
                                currencyCode,
                                accountIdentifier,
                                accountName
                        );
                    }

                    throw new PaymentGatewayException("Recipient resolution failed across gateways.");
                });
    }

    // Comment: Wraps Paystack customer creation so transient gateway errors allow failover
    private String tryCreatePaystackCustomer(String senderEmail, String senderFirstName, String senderLastName, String senderPhoneNumber) {
        try {
            return paystackServices.createCustomer(senderEmail, senderFirstName, senderLastName, senderPhoneNumber);
        } catch (Exception ex) {
            log.warn("Paystack createCustomer failed for senderEmail={}, falling back to Flutterwave: {}", senderEmail, ex.getMessage());
            return null;
        }
    }

    // Comment: Wraps Flutterwave customer creation so failures return null cleanly when unavailable
    private String tryCreateFlutterwaveCustomer(String senderEmail, String senderFirstName, String senderLastName, String senderPhoneNumber) {
        try {
            return flutterwaveServices.createCustomer(senderEmail, senderFirstName, senderLastName, senderPhoneNumber);
        } catch (Exception ex) {
            log.warn("Flutterwave createCustomer failed for senderEmail={}: {}", senderEmail, ex.getMessage());
            return null;
        }
    }

    // Comment: Wraps Paystack recipient creation so failures allow failover to Flutterwave
    private String tryCreatePaystackRecipient(
            String railType,
            String accountName,
            String accountNumber,
            String institutionCode,
            String currency
    ) {
        try {
            return paystackServices.createRecipient(railType, accountName, accountNumber, institutionCode, currency);
        } catch (Exception ex) {
            log.warn("Paystack createRecipient failed for account={}, falling back to Flutterwave: {}",
                    accountNumber, ex.getMessage());
            return null;
        }
    }

    // Comment: Wraps Flutterwave recipient/beneficiary creation
    private String tryCreateFlutterwaveRecipient(
            String railType,
            String accountName,
            String accountNumber,
            String institutionCode,
            String currency
    ) {
        try {
            return flutterwaveServices.createRecipient(railType, accountName, accountNumber, institutionCode, currency);
        } catch (Exception ex) {
            log.warn("Flutterwave createRecipient failed for account={}: {}", accountNumber, ex.getMessage());
            return null;
        }
    }

    // Comment: Resolves destination rail type for bank vs. mobile money payouts by country code
    private String resolveRailType(String countryCode, Datatypes.PayoutType payoutRail) {
        if (Datatypes.PayoutType.MOBILE_MONEY.equals(payoutRail)) {
            return "mobile_money";
        }
        return switch (countryCode == null ? "" : countryCode.trim().toUpperCase()) {
            case "GH" -> "ghipss";
            case "ZA" -> "basa";
            case "KE" -> "kepss";
            default -> "nuban";
        };
    }

    // Comment: Placeholder helper showing where to attach gateway reference and initial PENDING status to TransactionModel
    private TransactionModel buildPendingTransaction(
            TransactionModel txn,
            BigDecimal amount,
            String currencyCode,
            String reference,
            String transferCode,
            Datatypes.TransactionStatus status,
            Datatypes.Gateway gateway
    ) {
        txn.setDestinationAmount(amount);
        txn.setDestinationCurrencyCode(currencyCode);
        txn.setGateway(gateway);
        txn.setTransferCode(transferCode);
        txn.setStatus(status);
        txn.setExternalReferenceId(reference);
        txn.setStatus(status);
        return txn;
    }
}