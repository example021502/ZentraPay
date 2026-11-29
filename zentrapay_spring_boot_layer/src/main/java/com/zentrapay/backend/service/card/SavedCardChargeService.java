package com.zentrapay.backend.service.card;

import com.zentrapay.backend.dto.gateway.GatewayChargeStatus;
import com.zentrapay.backend.dto.payment.TopupVerifyDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserCardModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.service.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.common.Money;
import com.zentrapay.backend.service.common.Utils;
import com.zentrapay.backend.service.gateway.FlutterwaveServices;
import com.zentrapay.backend.service.gateway.PaystackServices;
import com.zentrapay.backend.service.payment.AccountFundingService;
import com.zentrapay.backend.service.payment.LedgerOperations;
import com.zentrapay.backend.service.payment.PaymentWebhookService;
import com.zentrapay.backend.service.payment.TransactionRecorder;
import com.zentrapay.backend.service.user.PinService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.UUID;

// Topping up with a card saved earlier. A saved card only works on the gateway that issued its token
@Service
@RequiredArgsConstructor
public class SavedCardChargeService {

    private final UserRepository userRepository;
    private final AccountsServices accountsServices;
    private final PinService pinService;
    private final CardVaultService cardVaultService;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;
    private final LedgerOperations ledgerOperations;
    private final PaymentWebhookService paymentWebhookService;
    private final TransactionRecorder transactionRecorder;
    private final AccountFundingService accountFundingService;

    public TopupVerifyDTO chargeCard(UUID userId, UUID cardId, BigDecimal amount, String currencyCode, String pin) {
        UserModel user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        String currency = Money.code(currencyCode);
        BigDecimal money = Money.requirePositive(amount);

        TransactionModel draft = new TransactionModel();
        draft.setInternalReferenceId(Utils.getRandomId("FUND-"));
        draft.setIdempotencyKey("fund:" + UUID.randomUUID());
        draft.setTransactionType(Datatypes.TransactionType.CASH_IN_CARD);
        draft.setAmount(money);
        draft.setSourceCurrencyCode(currency);
        draft.setDestinationCurrencyCode(currency);
        draft.setDestinationAmount(money);
        draft.setPurpose("Account top-up from a saved card");
        draft.setReceiverId(userId);
        draft.setReceiverName(user.getFirstName() + " " + user.getLastName());
        draft.setReceiverEmail(user.getEmail());
        draft.setReceiverPhoneNumber(user.getPhoneNumber());

        UserCardModel card;
        Datatypes.Gateway gateway;
        try {
            card = cardVaultService.activeCard(userId, cardId);
            draft.setSenderName(CardVaultService.label(card));
            draft.setPurpose("Account top-up from " + CardVaultService.label(card));
            if (user.getStatus() != Datatypes.UserStatus.ACTIVE) {
                throw new IllegalArgumentException("Your account is " + user.getStatus().name().toLowerCase() + " at the moment");
            }
            pinService.requireValid(user, pin);
            if (CardVaultService.isExpired(card)) {
                throw new IllegalArgumentException("This card has expired. Please pay with a new card.");
            }
            AccountsModel account = accountsServices.requireActiveAccount(userId, currency);
            draft.setDestinationIdentifier(account.getZentag());
            gateway = Datatypes.Gateway.valueOf(card.getProvider());
        } catch (RuntimeException e) {
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        TransactionModel txn = ledgerOperations.recordFundingAttempt(draft);
        String reference = LedgerOperations.gatewayReference(txn);
        ledgerOperations.assignGateway(txn.getId(), gateway);

        GatewayChargeStatus result;
        try {
            String token = cardVaultService.tokenOf(card);
            result = switch (gateway) {
                case PAYSTACK -> paystackServices.chargeSavedCard(token, user.getEmail(), money, currency, reference);
                case FLUTTERWAVE -> flutterwaveServices.chargeSavedCard(token, user.getEmail(),
                        user.getCountryCode().toUpperCase(), money, currency, reference);
                case ONAFRIQ -> throw new PaymentGatewayException("Cards cannot be charged on Onafriq");
            };
        } catch (PaymentGatewayException e) {
            if (e.isOutcomeUnknown()) {
                return accountFundingService.verifyTopup(userId, reference);
            }
            ledgerOperations.failFunding(txn.getId(), "Card charge refused: " + e.getMessage());
            throw new PaymentGatewayException("Your card could not be charged. Please try another way to pay.");
        }
        if (result.successful()) {
            paymentWebhookService.checkoutPaid(reference, result.amount(), result.currency());
            cardVaultService.markUsed(card.getId());
        } else if (result.finalFailure()) {
            ledgerOperations.failFunding(txn.getId(), "Your card was declined");
        }
        return accountFundingService.verifyTopup(userId, reference);
    }
}
