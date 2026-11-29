package com.zentrapay.backend.service.payment;

import com.zentrapay.backend.dto.payment.TransactionRequest;
import com.zentrapay.backend.dto.payment.VerifiedAccountDTO;
import com.zentrapay.backend.dto.payment.VerifyAccountRequestDTO;
import com.zentrapay.backend.dto.transaction.TransactionDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.service.AccountsLimit.AccountsLimitServices;
import com.zentrapay.backend.service.CountriesServices;
import com.zentrapay.backend.service.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.service.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.common.IdempotencyKeys;
import com.zentrapay.backend.service.common.Money;
import com.zentrapay.backend.service.common.Utils;
import com.zentrapay.backend.service.transaction.TransactionsServices;
import com.zentrapay.backend.service.user.PinService;
import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.Locale;
import java.util.Optional;
import java.util.UUID;

/**
 * National payments: to another ZentraPay user, a bank account or a mobile money wallet in the sender's
 * own country. A national payment has one currency; it is never converted on the way. Cross-border
 * payments belong to the remittance service.
 * <p>
 * Not one big database transaction on purpose: the debit has to be committed before a gateway is called,
 * and each step that moves money is its own transaction inside LedgerOperations.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PaymentServices {

    private final UserRepository userRepository;
    private final AccountsServices accountsServices;
    private final CurrenciesServices currenciesServices;
    private final CountriesServices countriesServices;
    private final AccountsLimitServices accountsLimitServices;
    private final TransactionsServices transactionsServices;
    private final LedgerOperations ledgerOperations;
    private final NationalPayoutService nationalPayoutService;
    private final AccountVerificationService accountVerificationService;
    private final DestinationTokenService destinationTokenService;
    private final TransactionRecorder transactionRecorder;
    private final PinService pinService;
    private final EntityManager entityManager;

    // What has to happen once every check has passed: either an internal transfer or a gateway payout
    private record Plan(AccountsModel from, AccountsModel to, NationalPayoutService.Payout payout) {
    }

    public TransactionDTO initialize(UUID userId, TransactionRequest req) {
        Datatypes.TransactionType type = req.resolvedType();
        if (type != Datatypes.TransactionType.P2P_TRANSFER && type != Datatypes.TransactionType.CASH_OUT_BANK
                && type != Datatypes.TransactionType.CASH_OUT_MOMO) {
            throw new IllegalArgumentException(
                    "This payment type is not supported here. Use Top Up to add money to your account.");
        }
        Optional<TransactionModel> earlier = transactionsServices.findByIdempotencyKey(userId, req.idempotencyKey());
        if (earlier.isPresent()) {
            return replay(earlier.get(), userId, type, req);
        }

        UserModel sender = requireUser(userId);
        TransactionModel draft = newDraft(sender, req, type);
        Plan plan;
        try {
            plan = prepare(sender, req, type, draft);
        } catch (RuntimeException e) {
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        TransactionModel moved;
        try {
            moved = plan.payout() == null
                    ? ledgerOperations.transferBetweenAccounts(draft, plan.from().getId(), plan.to().getId())
                    : ledgerOperations.debitForPayout(draft, plan.from().getId());
        } catch (DataIntegrityViolationException e) {
            // A second request with the same key arrived at the same moment; nothing was taken twice
            entityManager.clear();
            return transactionsServices.findByIdempotencyKey(userId, req.idempotencyKey())
                    .map(txn -> replay(txn, userId, type, req))
                    .orElseThrow(() -> e);
        } catch (IllegalArgumentException e) {
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        if (plan.payout() != null) {
            moved = nationalPayoutService.send(moved, plan.payout());
        }
        return transactionsServices.toDto(moved, userId);
    }

    private Plan prepare(UserModel sender, TransactionRequest req, Datatypes.TransactionType type, TransactionModel draft) {
        if (sender.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("Your account is " + sender.getStatus().name().toLowerCase() + " at the moment");
        }
        pinService.requireValid(sender, req.pin());
        countriesServices.requireSupportCountry(sender.getCountryCode());

        String currency = currenciesServices.requireSupportedCurrency(req.transfer().currencyCode());
        BigDecimal amount = Money.requirePositive(req.transfer().amount());
        accountsLimitServices.checkSendLimit(sender, amount, currency);

        AccountsModel to = null;
        NationalPayoutService.Payout payout = null;
        if (type == Datatypes.TransactionType.P2P_TRANSFER) {
            to = prepareWalletTransfer(sender, req, draft, currency, amount);
        } else {
            payout = preparePayout(sender, req, type, draft, currency, amount);
        }
        AccountsModel from = accountsServices.checkBalance(sender.getId(), currency, amount);
        return new Plan(from, to, payout);
    }

    private AccountsModel prepareWalletTransfer(UserModel sender, TransactionRequest req, TransactionModel draft,
                                                String currency, BigDecimal amount) {
        if (req.appUser() == null) {
            throw new IllegalArgumentException("Recipient information missing");
        }
        UserModel receiver = requireUser(req.appUser().userId());
        draft.setReceiverId(receiver.getId());
        draft.setReceiverName(fullName(receiver));
        draft.setReceiverEmail(receiver.getEmail());
        draft.setReceiverPhoneNumber(receiver.getPhoneNumber());
        if (receiver.getId().equals(sender.getId())) {
            throw new IllegalArgumentException("You cannot send money to yourself");
        }
        if (receiver.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("The recipient cannot receive money at the moment");
        }
        requireSameCountry(sender, receiver.getCountryCode(), "The recipient is");

        String zentag = req.appUser().zentag();
        AccountsModel account;
        if (zentag != null && !zentag.isBlank()) {
            account = accountsServices.findByZentag(zentag)
                    .filter(a -> a.getUserId().equals(receiver.getId()))
                    .orElseThrow(() -> new IllegalArgumentException("That account does not belong to the recipient"));
            if (!account.getCurrencyCode().equalsIgnoreCase(currency)) {
                String other = account.getCurrencyCode();
                throw new IllegalArgumentException("That account holds " + other + ". Convert your money to " + other
                        + " with the currency converter first, then send in " + other + ".");
            }
        } else {
            account = accountsServices.findAccount(receiver.getId(), currency)
                    .orElseThrow(() -> new IllegalArgumentException("The recipient has no " + currency
                            + " account. Convert your money to a currency they hold, then send in that currency."));
        }
        if (account.getStatus() != Datatypes.AccountStatus.ACTIVE) {
            throw new IllegalArgumentException("The recipient's account cannot receive money at the moment");
        }
        accountsLimitServices.checkReceiveLimit(receiver, amount, currency);
        draft.setDestinationIdentifier(account.getZentag());
        return account;
    }

    private NationalPayoutService.Payout preparePayout(UserModel sender, TransactionRequest req,
                                                       Datatypes.TransactionType type, TransactionModel draft,
                                                       String currency, BigDecimal amount) {
        boolean bank = type == Datatypes.TransactionType.CASH_OUT_BANK;
        String token = bank
                ? req.bank() == null ? null : req.bank().verificationToken()
                : req.mobileMoney() == null ? null : req.mobileMoney().verificationToken();
        if (token == null) {
            throw new IllegalArgumentException(bank ? "Bank information missing" : "Mobile money information missing");
        }
        DestinationTokenService.Destination dest = destinationTokenService.open(sender.getId(), token);
        if (!(bank ? "BANK" : "MOBILE_MONEY").equals(dest.type())) {
            throw new IllegalArgumentException("Please verify the account again before sending");
        }
        String accountName = dest.accountName() == null || dest.accountName().isBlank()
                ? dest.accountNumber() : dest.accountName();
        draft.setReceiverName(accountName);
        draft.setDestinationIdentifier(DestinationTokenService.mask(dest.accountNumber()));
        if (!bank) {
            draft.setReceiverPhoneNumber(dest.accountNumber());
        }

        String country = dest.countryCode() == null || dest.countryCode().isBlank()
                ? sender.getCountryCode() : dest.countryCode();
        requireSameCountry(sender, country, bank ? "That bank is" : "That mobile money network is");
        String local = currenciesServices.localCurrency(country);
        if (!local.equalsIgnoreCase(currency)) {
            throw new IllegalArgumentException("National bank and mobile money payments are made in " + local
                    + ". Convert your " + currency + " to " + local + " with the currency converter first, then send.");
        }
        NationalPayoutService.Payout payout = new NationalPayoutService.Payout(
                bank ? Datatypes.PayoutType.BANK : Datatypes.PayoutType.MOBILE_MONEY,
                country.toUpperCase(Locale.ROOT), currency, dest.destinationId(), dest.destinationCode(),
                dest.destinationName(), dest.accountNumber(), accountName, amount, draft.getPurpose());
        nationalPayoutService.requireDeliverable(payout);
        return payout;
    }

    // Asks who owns a bank account or wallet, and returns an encrypted token to pay it with
    public VerifiedAccountDTO verifyAccount(UUID userId, VerifyAccountRequestDTO req) {
        UserModel sender = requireUser(userId);
        String country = req.countryCode() == null || req.countryCode().isBlank()
                ? sender.getCountryCode() : req.countryCode();
        country = countriesServices.requireSupportCountry(country).getCode().toUpperCase(Locale.ROOT);
        String number = req.accountNumber().trim();

        if ("MOBILE_MONEY".equalsIgnoreCase(req.destinationType())) {
            String networkName = accountVerificationService
                    .findNetwork(req.destinationId(), req.destinationCode(), country).getName();
            Optional<AccountVerificationService.Verified> found = accountVerificationService
                    .verifyMobileMoney(req.destinationId(), req.destinationCode(), number, country);
            String name = found.map(AccountVerificationService.Verified::accountName).orElse(null);
            UUID gatewayId = found.map(AccountVerificationService.Verified::gatewayId).orElse(null);
            String token = destinationTokenService.issue(userId, new DestinationTokenService.Destination(
                    "MOBILE_MONEY", req.destinationId(), req.destinationCode(), country, number, name, networkName,
                    found.isPresent(), gatewayId));
            return new VerifiedAccountDTO(found.isPresent(), gatewayId, name,
                    DestinationTokenService.mask(number), networkName, country, token);
        }
        if ("BANK".equalsIgnoreCase(req.destinationType())) {
            // A bank abroad that only Onafriq reaches has no name lookup: the sender types the recipient's name
            if (!country.equalsIgnoreCase(sender.getCountryCode())) {
                Optional<BanksModel> abroad = accountVerificationService
                        .bankWithoutNameLookup(req.destinationId(), req.destinationCode(), country);
                if (abroad.isPresent()) {
                    String bankName = abroad.get().getName();
                    String token = destinationTokenService.issue(userId, new DestinationTokenService.Destination(
                            "BANK", req.destinationId(), req.destinationCode(), country, number, null,
                            bankName, false, null));
                    return new VerifiedAccountDTO(false, null, null,
                            DestinationTokenService.mask(number), bankName, country, token);
                }
            }
            AccountVerificationService.Verified v = accountVerificationService
                    .verifyBank(req.destinationId(), req.destinationCode(), number, country);
            String token = destinationTokenService.issue(userId, new DestinationTokenService.Destination(
                    "BANK", req.destinationId(), req.destinationCode(), country, number, v.accountName(),
                    v.destinationName(), true, v.gatewayId()));
            return new VerifiedAccountDTO(true, v.gatewayId(), v.accountName(),
                    DestinationTokenService.mask(number), v.destinationName(), country, token);
        }
        throw new IllegalArgumentException("Destination type must be BANK or MOBILE_MONEY");
    }

    private TransactionDTO replay(TransactionModel existing, UUID userId, Datatypes.TransactionType type,
                                  TransactionRequest req) {
        boolean same = existing.getTransactionType() == type
                && existing.getAmount().compareTo(req.transfer().amount()) == 0
                && existing.getSourceCurrencyCode().equalsIgnoreCase(req.transfer().currencyCode().trim());
        if (!same) {
            throw new IllegalArgumentException("This idempotency key was already used for a different payment");
        }
        return transactionsServices.toDto(existing, userId);
    }

    private TransactionModel newDraft(UserModel sender, TransactionRequest req, Datatypes.TransactionType type) {
        String currency = req.transfer().currencyCode().trim().toUpperCase(Locale.ROOT);
        BigDecimal amount = Money.scale(req.transfer().amount());
        String purpose = req.transfer().purpose() == null || req.transfer().purpose().isBlank()
                ? "General account transfer" : req.transfer().purpose().trim();
        TransactionModel draft = new TransactionModel();
        draft.setIdempotencyKey(IdempotencyKeys.scoped(sender.getId(), req.idempotencyKey()));
        draft.setInternalReferenceId(Utils.getRandomId(Utils.getInternalReferencePrefix));
        draft.setTransactionType(type);
        draft.setAmount(amount);
        draft.setSourceCurrencyCode(currency);
        // National payments have exactly one currency
        draft.setDestinationCurrencyCode(currency);
        draft.setDestinationAmount(amount);
        draft.setPurpose(purpose);
        draft.setSenderId(sender.getId());
        draft.setSenderName(fullName(sender));
        draft.setSenderEmail(sender.getEmail());
        draft.setSenderPhoneNumber(sender.getPhoneNumber());
        return draft;
    }

    private void requireSameCountry(UserModel sender, String destinationCountry, String subject) {
        if (!sender.getCountryCode().equalsIgnoreCase(destinationCountry)) {
            throw new IllegalArgumentException(subject
                    + " in another country. Please use ZRemit for cross-border transfers.");
        }
    }

    private UserModel requireUser(UUID userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private static String fullName(UserModel user) {
        return user.getFirstName() + " " + user.getLastName();
    }
}
