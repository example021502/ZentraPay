package com.zentrapay.backend.service.payment;

import com.zentrapay.backend.dto.payment.RetryDTOs.RetryCheckDTO;
import com.zentrapay.backend.dto.payment.TransactionRequest;
import com.zentrapay.backend.dto.transaction.TransactionDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.service.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.transaction.TransactionsServices;
import com.zentrapay.backend.service.user.PinService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.Optional;
import java.util.UUID;

// Repeating a failed national payment to another ZentraPay user
@Slf4j
@Service
@RequiredArgsConstructor
public class TransactionRetryService {

    static final String KEY_PREFIX = "RTY-";

    private final TransactionRepository transactionRepository;
    private final UserRepository userRepository;
    private final TransactionsServices transactionsServices;
    private final AccountsServices accountsServices;
    private final PaymentServices paymentServices;
    private final PinService pinService;

    public RetryCheckDTO check(UUID userId, UUID transactionId) {
        return evaluate(userId, transactionId).check();
    }

    public TransactionDTO retry(UUID userId, UUID transactionId, String pin) {
        Evaluation e = evaluate(userId, transactionId);
        if (!e.check().retryable()) {
            throw new IllegalArgumentException(e.check().message());
        }
        pinService.requireValid(e.sender(), pin);
        TransactionModel failed = e.failed();
        TransactionRequest request = new TransactionRequest(
                pin,
                // One key per failed payment, so a failed payment is retried successfully at most once
                KEY_PREFIX + failed.getId(),
                new TransactionRequest.TransferDetails(failed.getAmount(), failed.getSourceCurrencyCode(), failed.getPurpose()),
                new TransactionRequest.AppUserDetails(failed.getReceiverId(), failed.getDestinationIdentifier()),
                null, null, Datatypes.TransactionType.P2P_TRANSFER, null);
        log.info("Retrying failed payment {} for user {}", failed.getInternalReferenceId(), userId);
        return paymentServices.initialize(userId, request);
    }

    private record Evaluation(RetryCheckDTO check, TransactionModel failed, UserModel sender) {
    }

    private Evaluation evaluate(UUID userId, UUID transactionId) {
        TransactionModel failed = transactionRepository.findById(transactionId)
                .filter(t -> userId.equals(t.getSenderId()))
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
        UserModel sender = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));

        if (failed.getStatus() != Datatypes.TransactionStatus.FAILED
                && failed.getStatus() != Datatypes.TransactionStatus.EXPIRED) {
            throw new IllegalArgumentException("Only a failed payment can be retried");
        }
        if (failed.getTransactionType() != Datatypes.TransactionType.P2P_TRANSFER) {
            boolean payout = failed.getTransactionType() == Datatypes.TransactionType.CASH_OUT_BANK
                    || failed.getTransactionType() == Datatypes.TransactionType.CASH_OUT_MOMO;
            return no(failed, sender, payout
                    ? "For your safety the full account number is not kept, so this payment cannot be repeated automatically. "
                    + "Start a new transfer and verify the account again."
                    : "This kind of payment cannot be retried.");
        }
        Optional<TransactionModel> earlier =
                transactionsServices.findByIdempotencyKey(userId, KEY_PREFIX + failed.getId());
        if (earlier.isPresent()) {
            TransactionModel r = earlier.get();
            boolean failedAgain = r.getStatus() == Datatypes.TransactionStatus.FAILED
                    || r.getStatus() == Datatypes.TransactionStatus.EXPIRED;
            return no(failed, sender, failedAgain
                    ? "This payment was retried and failed again (" + nz(r.getFailureReason(), "see the newest attempt")
                    + "). Retry the newest attempt in your history."
                    : "This payment was already retried and is " + r.getStatus().name().toLowerCase() + ".");
        }
        if (sender.getStatus() != Datatypes.UserStatus.ACTIVE) {
            return invalid(failed, sender, "Your account is " + sender.getStatus().name().toLowerCase()
                    + " at the moment, so this payment cannot be retried.");
        }
        if (failed.getReceiverId() == null) {
            return invalid(failed, sender, "The receiver of this payment is unknown, so it cannot be retried.");
        }
        UserModel receiver = userRepository.findById(failed.getReceiverId()).orElse(null);
        if (receiver == null) {
            return invalid(failed, sender, "The receiver no longer exists on ZentraPay.");
        }
        if (receiver.getId().equals(sender.getId())) {
            return invalid(failed, sender, "You cannot send money to yourself.");
        }
        if (receiver.getStatus() != Datatypes.UserStatus.ACTIVE) {
            return invalid(failed, sender, "The receiver's account cannot receive money at the moment.");
        }
        if (!nz(sender.getCountryCode(), "").equalsIgnoreCase(nz(receiver.getCountryCode(), ""))
                || !failed.getSourceCurrencyCode().equalsIgnoreCase(failed.getDestinationCurrencyCode())) {
            return invalid(failed, sender, "This was a cross-border payment. Use ZRemit to send it again.");
        }
        Optional<AccountsModel> account =
                accountsServices.findAccount(receiver.getId(), failed.getDestinationCurrencyCode());
        if (account.isEmpty() || account.get().getStatus() != Datatypes.AccountStatus.ACTIVE) {
            return invalid(failed, sender, "The receiver has no active " + failed.getDestinationCurrencyCode()
                    + " account to receive this payment.");
        }
        String name = nz(failed.getReceiverName(), receiver.getFirstName() + " " + receiver.getLastName());
        return new Evaluation(new RetryCheckDTO(true, "Both accounts are valid. Enter your PIN to try again.", name,
                failed.getAmount(), failed.getSourceCurrencyCode()), failed, sender);
    }

    private Evaluation no(TransactionModel failed, UserModel sender, String message) {
        return new Evaluation(new RetryCheckDTO(false, message, failed.getReceiverName(), failed.getAmount(),
                failed.getSourceCurrencyCode()), failed, sender);
    }

    // Keeps the reason on the failed payment, so the history explains why it cannot be repeated
    private Evaluation invalid(TransactionModel failed, UserModel sender, String message) {
        if (!message.equals(failed.getFailureReason())) {
            failed.setFailureReason(message.length() > 250 ? message.substring(0, 250) : message);
            transactionRepository.save(failed);
        }
        return no(failed, sender, message);
    }

    private static String nz(String value, String fallback) {
        return value == null || value.isBlank() ? fallback : value;
    }
}
