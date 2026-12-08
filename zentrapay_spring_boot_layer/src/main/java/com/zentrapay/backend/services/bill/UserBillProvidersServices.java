package com.zentrapay.backend.services.bill;

import com.zentrapay.backend.dto.bill.BillPaymentHistoryDTO;
import com.zentrapay.backend.dto.bill.BillProviderDTO;
import com.zentrapay.backend.dto.bill.BillTransactionDTO;
import com.zentrapay.backend.dto.bill.PayRequestDTO;
import com.zentrapay.backend.dto.bill.PayResponseDTO;
import com.zentrapay.backend.dto.bill.PaymentSummaryDTO;
import com.zentrapay.backend.dto.bill.ValidateRequestDTO;
import com.zentrapay.backend.dto.bill.ValidateResponseDTO;
import com.zentrapay.backend.dto.gateway.FlutterwaveBillPaymentResponseDTO;
import com.zentrapay.backend.dto.gateway.FlutterwaveValidateBillAccountResponseDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.BillPaymentModel;
import com.zentrapay.backend.entity.BillProviderModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.BillPaymentRepository;
import com.zentrapay.backend.repository.BillProviderRepository;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.services.AccountsLimit.AccountsLimitServices;
import com.zentrapay.backend.services.CountriesServices;
import com.zentrapay.backend.services.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.services.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.services.common.Datatypes;
import com.zentrapay.backend.services.common.IdempotencyKeys;
import com.zentrapay.backend.services.common.Money;
import com.zentrapay.backend.services.common.Utils;
import com.zentrapay.backend.services.gateway.FlutterwaveServices;
import com.zentrapay.backend.services.gateway.GatewayServices;
import com.zentrapay.backend.services.LedgerOperations;
import com.zentrapay.backend.services.TransactionRecorder;
import com.zentrapay.backend.services.transaction.TransactionsServicesReference;
import com.zentrapay.backend.services.PinService;
import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Bill providers (directory) and bill payments (electricity, TV, airtime, etc.).
 *
 * <p>Bills are national payments: the biller is in the user's country and one currency is used. They are
 * paid through Flutterwave, because Paystack offers no bill payment API.
 *
 * <p>Money-safe order: check everything, debit the account, call the gateway outside the database
 * transaction, then settle, refund on a definite refusal, or keep PENDING when the outcome is unknown.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class UserBillProvidersServices {

    private final CountriesServices countriesServices;
    private final CurrenciesServices currenciesServices;
    private final AccountsLimitServices accountsLimitServices;
    private final AccountsServices accountsServices;
    private final BillProviderRepository billProviderRepository;
    private final BillPaymentRepository billPaymentRepository;
    private final TransactionRepository transactionRepository;
    private final UserRepository userRepository;
    private final BillPaymentsServices billPaymentsServices;
    private final BillProvidersServices billProvidersServices;
    private final FlutterwaveServices flutterwaveServices;
    private final GatewayServices gatewayServices;
    private final LedgerOperations ledgerOperations;
    private final TransactionsServicesReference transactionsServices;
    private final TransactionRecorder transactionRecorder;
    private final PinService pinService;
    private final TransactionTemplate transactionTemplate;
    private final EntityManager entityManager;

    // ==================================================================
    // Directory
    // ==================================================================

    @Transactional(readOnly = true)
    public List<BillProviderDTO> listProviders(UUID userId, String countryCode) {
        String country = countryCode == null || countryCode.isBlank()
                ? requireUser(userId).getCountryCode() : countryCode;
        country = countriesServices.requireSupportCountry(country).getCode();
        return dedupeByBiller(billProviderRepository.findByCountryCodeIgnoreCaseAndActiveTrueOrderByName(country))
                .stream()
                .map(UserBillProvidersServices::toDTO)
                .toList();
    }

    // ==================================================================
    // Validate the customer reference (meter number, smartcard, phone ...)
    // ==================================================================

    public ValidateResponseDTO validate(ValidateRequestDTO request) {
        BillProviderModel provider = requirePayableProvider(request.providerId());
        FlutterwaveValidateBillAccountResponseDTO result = flutterwaveServices.validateBillAccount(
                provider.getCode(), provider.getChannelCode(), requireReference(request.customerReference()));
        if (result != null && result.accepted()) {
            return new ValidateResponseDTO(true, result.data().name());
        }
        throw new IllegalArgumentException(
                "Account validation failed. Please verify your customer reference and try again.");
    }

    // ==================================================================
    // Pay
    // ==================================================================

    public PayResponseDTO pay(UUID userId, PayRequestDTO request) {
        String customer = requireReference(request.customerReference());
        Optional<TransactionModel> earlier =
                transactionsServices.findByIdempotencyKey(userId, request.idempotencyKey());
        if (earlier.isPresent()) {
            return replay(earlier.get(), request, customer);
        }

        UserModel user = requireUser(userId);
        BillProviderModel provider = billProviderRepository.findById(request.providerId())
                .orElseThrow(() -> new ResourceNotFoundException("Bill provider not found"));
        TransactionModel draft = newDraft(user, provider, request, customer);
        AccountsModel from;
        try {
            from = check(user, provider, request, draft);
        } catch (RuntimeException e) {
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        TransactionModel debited;
        try {
            // The debit and the bill record are saved together or not at all
            debited = transactionTemplate.execute(status -> {
                TransactionModel txn = ledgerOperations.debitForPayout(draft, from.getId());
                billPaymentsServices.addNew(txn, provider.getId(), customer);
                return txn;
            });
        } catch (DataIntegrityViolationException e) {
            entityManager.clear();
            return transactionsServices.findByIdempotencyKey(userId, request.idempotencyKey())
                    .map(txn -> replay(txn, request, customer))
                    .orElseThrow(() -> e);
        } catch (IllegalArgumentException e) {
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        TransactionModel txn = deliver(debited, provider, customer);
        BillPaymentModel record = billPaymentsServices.findByTransaction(txn.getId())
                .orElseThrow(() -> new IllegalStateException("Bill payment record missing"));
        try {
            billProvidersServices.remember(userId, provider, customer, txn.getSourceCurrencyCode(), request.accountName());
        } catch (RuntimeException e) {
            // Saving the biller for next time must never affect a payment that went through
            log.warn("Could not save the biller account for user {}: {}", userId, e.getMessage());
        }
        return response(record, txn, provider);
    }

    private AccountsModel check(UserModel user, BillProviderModel provider, PayRequestDTO request,
                                TransactionModel draft) {
        if (user.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("Your account is " + user.getStatus().name().toLowerCase() + " at the moment");
        }
        pinService.requireValid(user, request.pin());
        requirePayable(provider);
        countriesServices.requireSupportCountry(provider.getCountryCode());
        if (!user.getCountryCode().equalsIgnoreCase(provider.getCountryCode())) {
            throw new IllegalArgumentException("Only bills in your own country can be paid");
        }
        String currency = currenciesServices.requireSupportedCurrency(draft.getSourceCurrencyCode());
        String local = currenciesServices.localCurrency(provider.getCountryCode());
        if (!local.equalsIgnoreCase(currency)) {
            throw new IllegalArgumentException("This bill is paid in " + local + ". Convert your " + currency + " to "
                    + local + " with the currency converter first, then pay.");
        }
        BigDecimal amount = Money.requirePositive(request.amount());
        accountsLimitServices.checkSendLimit(user, amount, currency);
        return accountsServices.checkBalance(user.getId(), currency, amount);
    }

    // Asks Flutterwave to pay a bill that has already been debited
    private TransactionModel deliver(TransactionModel debited, BillProviderModel provider, String customer) {
        Datatypes.Gateway gateway = Datatypes.Gateway.FLUTTERWAVE;
        String reference = LedgerOperations.gatewayReference(debited);

        TransactionModel current = transactionsServices.save(ledgerOperations.assignGateway(transactionsServices.getAndLockTransaction(debited.getId()), gateway));
        if (current.getStatus() != Datatypes.TransactionStatus.INITIATED) {
            return current;
        }
        try {
            FlutterwaveBillPaymentResponseDTO result = flutterwaveServices.payBill(
                    provider.getCode(), provider.getChannelCode(), provider.getCountryCode().toUpperCase(),
                    customer, debited.getSourceAmount(), reference);
            if (result == null || result.status() == null) {
                throw PaymentGatewayException.unknownOutcome("Flutterwave returned no answer", null);
            }
            if ("error".equalsIgnoreCase(result.status()) || "failed".equalsIgnoreCase(result.status())) {
                throw new PaymentGatewayException("Flutterwave refused the bill: " + result.message());
            }
            boolean settled = "success".equalsIgnoreCase(result.status()) && result.data() != null;
            TransactionModel updated = ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference,
                    result.data() == null ? null : result.data().flwRef(), settled);
            if (settled) {
                billPaymentsServices.saveToken(debited.getId(), result.data().rechargeToken());
            }
            return updated;
        } catch (PaymentGatewayException e) {
            if (e.isOutcomeUnknown()) {
                log.warn("Bill payment {} outcome UNKNOWN - kept PENDING: {}", reference, e.getMessage());
                return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, null, false);
            }
            log.warn("Bill payment {} refused: {}", reference, e.getMessage());
            if (!ledgerOperations.refund(transactionsServices.getAndLockTransaction(debited.getId()), false, e.getMessage())) {
                return transactionsServices.getTransaction(debited.getId());
            }
            throw new PaymentGatewayException(
                    "The bill payment could not be completed and your money has been returned to your account.");
        } catch (RuntimeException e) {
            log.error("Bill payment {}: unexpected error, kept PENDING", reference, e);
            return ledgerOperations.markSubmitted(transactionsServices.getAndLockTransaction(debited.getId()), gateway, reference, null, false);
        }
    }

    // A repeated request returns the first payment without moving money again
    private PayResponseDTO replay(TransactionModel earlier, PayRequestDTO request, String customer) {
        BillPaymentModel record = billPaymentsServices.findByTransaction(earlier.getId()).orElse(null);
        boolean same = record != null
                && record.getProviderId().equals(request.providerId())
                && record.getCustomerReference().equals(customer)
                && record.getAmount().compareTo(request.amount()) == 0
                && record.getCurrencyCode().equalsIgnoreCase(request.currencyCode().trim());
        if (!same) {
            throw new IllegalArgumentException("This idempotency key was already used for a different payment");
        }
        BillProviderModel provider = billProviderRepository.findById(record.getProviderId())
                .orElseThrow(() -> new ResourceNotFoundException("Bill provider not found"));
        return response(record, earlier, provider);
    }

    // ==================================================================
    // History
    // ==================================================================

    @Transactional(readOnly = true)
    public List<BillPaymentHistoryDTO> history(UUID userId) {
        // Fetch up to 50 most recent bill payments for the user
        List<BillPaymentModel> payments = billPaymentRepository.findTop50ByUserIdOrderByCreatedAtDesc(userId);
        if (payments.isEmpty()) {
            return List.of();
        }

        // Batch-load related providers and transactions to avoid N+1 queries
        Map<UUID, BillProviderModel> providers = billProviderRepository
                .findAllById(payments.stream().map(BillPaymentModel::getProviderId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(BillProviderModel::getId, Function.identity()));

        Map<UUID, TransactionModel> transactions = transactionRepository
                .findAllById(payments.stream().map(BillPaymentModel::getTransactionId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(TransactionModel::getId, Function.identity()));

        return payments.stream().map(p -> {
            BillProviderModel provider = providers.get(p.getProviderId());
            TransactionModel txn = transactions.get(p.getTransactionId());
            return new BillPaymentHistoryDTO(
                    p.getId(),
                    provider == null ? null : provider.getName(),
                    p.getCustomerReference(),
                    p.getAmount(),
                    p.getCurrencyCode(),
                    txn == null ? p.getStatus() : txn.getStatus(),
                    p.getCreatedAt()
            );
        }).toList();
    }

    // ==================================================================
    // Helpers
    // ==================================================================

    private TransactionModel newDraft(UserModel user, BillProviderModel provider, PayRequestDTO request,
                                      String customer) {
        String currency = Money.code(request.currencyCode());
        BigDecimal amount = Money.scale(request.amount());
        TransactionModel draft = new TransactionModel();
        draft.setIdempotencyKey(IdempotencyKeys.scoped(user.getId(), request.idempotencyKey()));
        draft.setInternalReferenceId(Utils.getRandomId(Utils.getInternalReferencePrefix));
        draft.setTransactionType(Datatypes.TransactionType.BILL_PAYMENT);
        draft.setSourceAmount(amount);
        draft.setSourceCurrencyCode(currency);
        draft.setDestinationCurrencyCode(currency);
        draft.setDestinationAmount(amount);
        draft.setPurpose("Bill payment: " + provider.getName());
        draft.setSenderId(user.getId());
        draft.setSenderName(user.getFirstName() + " " + user.getLastName());
        draft.setSenderEmail(user.getEmail());
        draft.setSenderPhoneNumber(user.getPhoneNumber());
        draft.setReceiverName(provider.getName());
        draft.setDestinationIdentifier(customer);
        return draft;
    }

    private static String requireReference(String value) {
        String reference = value == null ? "" : value.trim();
        // The reference is put into gateway addresses, so only plain characters are accepted
        if (!reference.matches("[A-Za-z0-9+._-]{1,60}")) {
            throw new IllegalArgumentException("Please check the customer reference");
        }
        return reference;
    }

    private BillProviderModel requirePayableProvider(UUID providerId) {
        BillProviderModel provider = billProviderRepository.findById(providerId)
                .orElseThrow(() -> new ResourceNotFoundException("Bill provider not found"));
        requirePayable(provider);
        return provider;
    }

    // Active, routed through Flutterwave, and carrying the biller and item codes
    private void requirePayable(BillProviderModel provider) {
        boolean payable = Boolean.TRUE.equals(provider.getActive())
                && Datatypes.Gateway.FLUTTERWAVE == provider.getGateway()
                && gatewayServices.isEnabled(Datatypes.Gateway.FLUTTERWAVE)
                && provider.getChannelCode() != null && !provider.getChannelCode().isBlank()
                && provider.getCode() != null && !provider.getCode().isBlank();
        if (!payable) {
            throw new IllegalArgumentException("This bill provider cannot be paid right now");
        }
    }

    private UserModel requireUser(UUID userId) {
        return userRepository.findById(userId).orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private static List<BillProviderModel> dedupeByBiller(List<BillProviderModel> providers) {
        final Map<String, BillProviderModel> unique = new LinkedHashMap<>();
        for (BillProviderModel p : providers) {
            final String code = p.getCode();
            // Items of one biller (e.g. data bundles) are separate entries, told apart by their item code
            final String key = (code == null || code.isBlank())
                    ? normalize(p.getName()) : normalize(code) + "|" + normalize(p.getChannelCode());
            final BillProviderModel existing = unique.get(key);
            if (existing == null || prefers(p, existing)) {
                unique.put(key, p);
            }
        }
        return new ArrayList<>(unique.values());
    }

    private static String normalize(String value) {
        return value == null ? "" : value.trim().toLowerCase();
    }

    private static boolean prefers(BillProviderModel candidate, BillProviderModel current) {
        return hasLogo(candidate) && !hasLogo(current);
    }

    private static boolean hasLogo(BillProviderModel p) {
        return p.getLogoUrl() != null && !p.getLogoUrl().isBlank();
    }

    private static BillProviderDTO toDTO(BillProviderModel p) {
        return new BillProviderDTO(
                p.getId(),
                p.getCode(),
                p.getName(),
                p.getCategoryCode(),
                p.getCountryCode(),
                p.getLogoUrl(),
                p.getCreatedAt(),
                p.getUpdatedAt(),
                p.getChannelCode(),
                p.getIsCrossBorderAllowed(),
                p.getActive(),
                p.getFetchRequirement()
        );
    }

    private static PayResponseDTO response(BillPaymentModel record, TransactionModel txn, BillProviderModel provider) {
        return new PayResponseDTO(
                new PaymentSummaryDTO(record.getId(), txn.getStatus().name()),
                new BillTransactionDTO(
                        txn.getId(),
                        txn.getTransactionType().name(),
                        txn.getSourceAmount(),
                        txn.getSourceCurrencyCode(),
                        txn.getStatus().name(),
                        txn.getGateway(),
                        txn.getInternalReferenceId(),
                        provider.getName(),
                        txn.getDestinationIdentifier(),
                        txn.getPurpose(),
                        txn.getCreatedAt()
                ));
    }
}
