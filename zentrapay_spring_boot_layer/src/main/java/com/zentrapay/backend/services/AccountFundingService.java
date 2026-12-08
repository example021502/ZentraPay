package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.gateway.GatewayChargeStatus;
import com.zentrapay.backend.dto.gateway.GatewayCheckoutResult;
import com.zentrapay.backend.dto.gateway.GatewayCustomerDTO;
import com.zentrapay.backend.dto.transaction.response.CheckoutResponseDTO;
import com.zentrapay.backend.dto.transaction.TopupVerifyDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.GatewayCustomerModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.services.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.services.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.Money;
import com.zentrapay.backend.services.common.Utils;
import com.zentrapay.backend.services.gateway.FlutterwaveServices;
import com.zentrapay.backend.services.gateway.GatewayServices;
import com.zentrapay.backend.services.gateway.PaystackServices;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import tools.jackson.databind.ObjectMapper;

import java.math.BigDecimal;
import java.util.UUID;

/**
 * Adding money to an account through a gateway checkout. The account is credited only after the gateway
 * confirms the payment (webhook, status check or reconciliation). Paystack first, Flutterwave if it fails.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AccountFundingService {

    private final UserRepository userRepository;
    private final TransactionRepository transactionRepository;
    private final AccountsServices accountsServices;
    private final CurrenciesServices currenciesServices;
    private final LedgerOperations ledgerOperations;
    private final GatewayServices gatewayServices;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;
    private final PaymentWebhookService paymentWebhookService;
    private final TransactionRecorder transactionRecorder;
    private final ObjectMapper objectMapper;
    private final TransactionsServicesReference transactionsServices;

    public CheckoutResponseDTO startCheckout(UUID userId, BigDecimal amount, String currencyCode, boolean saveCard) {
        UserModel user = requireUser(userId);
        BigDecimal money = Money.requirePositive(amount);
        String currency = Money.code(currencyCode);
        TransactionModel draft = newFundingDraft(user, money, currency, "Account top-up");
        if (saveCard) {
            draft.setMetadata(objectMapper.createObjectNode().put("saveCard", true));
        }
        try {
            requireCanFund(user, draft);
        } catch (RuntimeException e) {
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        TransactionModel txn = ledgerOperations.recordFundingAttempt(draft);
        String reference = LedgerOperations.gatewayReference(txn);
        String lastError = "No payment provider is available";
        for (Datatypes.Gateway gateway : gatewayServices.nationalGateways()) {
            transactionsServices.save(ledgerOperations.assignGateway(transactionsServices.getAndLockTransaction(txn.getId()), gateway));
            try {
                GatewayCheckoutResult checkout = gateway == Datatypes.Gateway.PAYSTACK
                        ? paystackServices.initializeCheckout(user.getEmail(), money, currency, reference)
                        : flutterwaveServices.initializeCheckout(user.getEmail(),
                        user.getFirstName() + " " + user.getLastName(), user.getPhoneNumber(), money, currency, reference);
                return new CheckoutResponseDTO(checkout.accessCode(), reference, checkout.checkoutUrl(), gateway.name());
            } catch (PaymentGatewayException e) {
                // Even an unanswered request is safe to retry elsewhere: without a checkout link nobody can pay
                log.warn("Funding {}: {} could not start the checkout: {}", reference, gateway, e.getMessage());
                lastError = e.getMessage();
            }
        }
        ledgerOperations.failFunding(transactionsServices.getAndLockTransaction(txn.getId()), lastError);
        throw new PaymentGatewayException("We could not start the payment right now. Please try again in a moment.");
    }

    // Checks shared by every way of funding: the user may transact and holds an active account in the currency
    AccountsModel requireCanFund(UserModel user, TransactionModel draft) {
        if (user.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("Your account is " + user.getStatus().name().toLowerCase() + " at the moment");
        }
        String currency = currenciesServices.requireSupportedCurrency(draft.getDestinationCurrencyCode());
        AccountsModel account = accountsServices.requireActiveAccount(user.getId(), currency);
        draft.setDestinationIdentifier(account.getZentag());
        return account;
    }

    static TransactionModel newFundingDraft(UserModel user, BigDecimal money, String currency, String purpose) {
        TransactionModel draft = new TransactionModel();
        draft.setInternalReferenceId(Utils.getRandomId("FUND-"));
        draft.setIdempotencyKey("fund:" + UUID.randomUUID());
        draft.setTransactionType(Datatypes.TransactionType.WALLET_FUNDING);
        draft.setSourceAmount(money);
        draft.setSourceCurrencyCode(currency);
        draft.setDestinationCurrencyCode(currency);
        draft.setDestinationAmount(money);
        draft.setPurpose(purpose);
        draft.setReceiverId(user.getId());
        draft.setReceiverName(user.getFirstName() + " " + user.getLastName());
        draft.setReceiverEmail(user.getEmail());
        draft.setReceiverPhoneNumber(user.getPhoneNumber());
        return draft;
    }

    public GatewayCustomerDTO customerOn(UUID userId, Datatypes.Gateway gateway) {
        UserModel user = requireUser(userId);
        GatewayCustomerModel customer = gatewayServices.getOrCreateCustomer(user, gateway);
        return new GatewayCustomerDTO(customer.getId(), customer.getGatewayCustomerCode(), customer.getEmail(),
                user.getFirstName(), user.getLastName(), user.getPhoneNumber());
    }

    // What happened to a top-up; asks the gateway if we have not heard yet
    public TopupVerifyDTO verifyTopup(UUID userId, String reference) {
        UUID txnId = LedgerOperations.transactionIdFromReference(reference);
        TransactionModel txn = txnId == null ? null : transactionRepository.findById(txnId).orElse(null);
        if (txn == null || !userId.equals(txn.getReceiverId())
                || txn.getTransactionType() != Datatypes.TransactionType.WALLET_FUNDING) {
            throw new ResourceNotFoundException("Top-up not found");
        }
        if (txn.getStatus() == Datatypes.TransactionStatus.PENDING
                || txn.getStatus() == Datatypes.TransactionStatus.INITIATED) {
            refreshFromGateway(txn, reference);
            txn = transactionRepository.findById(txnId).orElse(txn);
        }
        String status = switch (txn.getStatus()) {
            case SUCCESS, RECEIVED -> "SUCCESS";
            case FAILED, EXPIRED, REVERSED -> "FAILED";
            default -> "PENDING";
        };
        String message = switch (status) {
            case "SUCCESS" -> "Your account has been topped up";
            case "FAILED" -> "The payment was not completed";
            default -> "We are waiting for the payment to be confirmed";
        };
        return new TopupVerifyDTO(reference, status, txn.getDestinationAmount(), txn.getDestinationCurrencyCode(), message);
    }

    private void refreshFromGateway(TransactionModel txn, String reference) {
        Datatypes.Gateway gateway = txn.getGateway();
        if (gateway == null || gateway == Datatypes.Gateway.ONAFRIQ) {
            return;
        }
        try {
            GatewayChargeStatus charge = gateway == Datatypes.Gateway.PAYSTACK
                    ? paystackServices.chargeStatus(reference)
                    : flutterwaveServices.chargeStatus(reference);
            if (charge.successful()) {
                paymentWebhookService.checkoutPaid(reference, charge.amount(), charge.currency());
            } else if (charge.finalFailure()) {
                paymentWebhookService.checkoutFailed(reference, gateway, gateway + ": checkout not completed");
            }
        } catch (PaymentGatewayException e) {
            log.info("Funding: could not confirm {} with the gateway yet: {}", reference, e.getMessage());
        }
    }

    private UserModel requireUser(UUID userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }
}
