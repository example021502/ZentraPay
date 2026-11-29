package com.zentrapay.backend.service.remit;

import com.zentrapay.backend.dto.remit.RemitQuoteRequestDTO;
import com.zentrapay.backend.dto.remit.RemitQuoteResponseDTO;
import com.zentrapay.backend.dto.remit.RemitRequestDTO;
import com.zentrapay.backend.dto.remit.RemitResponseDTO;
import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.entity.CountriesModel;
import com.zentrapay.backend.entity.FxQuoteModel;
import com.zentrapay.backend.entity.RemittanceModel;
import com.zentrapay.backend.entity.TransactionModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.FxQuoteRepository;
import com.zentrapay.backend.repository.RemittancesRepository;
import com.zentrapay.backend.repository.TransactionRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.service.AccountsLimit.AccountsLimitServices;
import com.zentrapay.backend.service.CountriesServices;
import com.zentrapay.backend.service.DigitalAccounts.AccountsServices;
import com.zentrapay.backend.service.DigitalAccounts.CurrenciesServices;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.common.IdempotencyKeys;
import com.zentrapay.backend.service.common.Money;
import com.zentrapay.backend.service.common.Utils;
import com.zentrapay.backend.service.fx.ExchangeRateService;
import com.zentrapay.backend.service.payment.DestinationTokenService;
import com.zentrapay.backend.service.payment.LedgerOperations;
import com.zentrapay.backend.service.payment.TransactionRecorder;
import com.zentrapay.backend.service.transaction.TransactionsServices;
import com.zentrapay.backend.service.user.PinService;
import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.ObjectMapper;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Cross-border remittance (ZRemit): the only payments that may change currency.
 * <p>
 * The sender first gets a quote showing the rate, fee and amounts; the quote is stored and the payment
 * uses exactly those figures. A ZentraPay user abroad is paid inside our ledger. A bank account or
 * mobile money wallet abroad is paid through Onafriq, which is used for nothing else.
 * Recipients in the sender's own country belong to the national payment flow.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RemittancesService {

    private enum Channel {USER, BANK, MOBILE_MONEY}

    private final UserRepository userRepository;
    private final RemittancesRepository remittancesRepository;
    private final TransactionRepository transactionRepository;
    private final FxQuoteRepository fxQuoteRepository;
    private final CountriesServices countriesServices;
    private final CurrenciesServices currenciesServices;
    private final AccountsServices accountsServices;
    private final AccountsLimitServices accountsLimitServices;
    private final ExchangeRateService exchangeRateService;
    private final TransactionsServices transactionsServices;
    private final LedgerOperations ledgerOperations;
    private final CrossBorderPayoutService crossBorderPayoutService;
    private final DestinationTokenService destinationTokenService;
    private final TransactionRecorder transactionRecorder;
    private final PinService pinService;
    private final TransactionTemplate transactionTemplate;
    private final ObjectMapper objectMapper;
    private final EntityManager entityManager;

    // Flat percentage fee on the amount sent - overridable per environment
    @Value("${app.remit.fee-percent:1.0}")
    private BigDecimal feePercent;

    @Value("${app.remit.quote-ttl-minutes:10}")
    private long quoteTtlMinutes;

    // ------------------------------------------------------------------ quote

    public RemitQuoteResponseDTO quote(UUID senderId, RemitQuoteRequestDTO req) {
        UserModel sender = requireUser(senderId);
        CountriesModel destination = countriesServices.requireSupportCountry(req.destinationCountryCode());
        String country = destination.getCode().toUpperCase(Locale.ROOT);
        requireCrossBorder(sender, country);
        String source = currenciesServices.requireSupportedCurrency(req.sourceCurrencyCode());
        String target = req.destinationCurrencyCode() == null || req.destinationCurrencyCode().isBlank()
                ? currenciesServices.requireSupportedCurrency(currenciesServices.localCurrency(country))
                : currenciesServices.requireSupportedCurrency(req.destinationCurrencyCode());
        BigDecimal amount = Money.requirePositive(req.amount());

        ExchangeRateService.RateInfo info = exchangeRateService.current(source, target);
        BigDecimal fee = feeFor(amount);

        FxQuoteModel quote = new FxQuoteModel();
        quote.setUserId(senderId);
        quote.setSourceCurrencyCode(source);
        quote.setDestinationCurrencyCode(target);
        quote.setDestinationCountryCode(country);
        quote.setRate(info.rate());
        quote.setRateId(info.rateId());
        quote.setRateEffectiveAt(info.effectiveAt());
        quote.setSourceAmount(amount);
        quote.setDestinationAmount(converted(amount, info.rate()));
        quote.setFee(fee);
        quote.setTotalDebit(Money.scale(amount.add(fee)));
        quote.setExpiresAt(LocalDateTime.now().plusMinutes(quoteTtlMinutes));
        return toQuoteDTO(fxQuoteRepository.save(quote));
    }

    // An indicative preview for the currency picker; nothing is stored and it cannot be paid with
    public RemitQuoteResponseDTO rates(String sourceCurrencyCode, String destinationCurrencyCode, BigDecimal amount) {
        BigDecimal safeAmount = amount == null || amount.signum() <= 0 ? Money.scale(BigDecimal.valueOf(100)) : Money.scale(amount);
        String source = currenciesServices.requireSupportedCurrency(sourceCurrencyCode);
        String target = currenciesServices.requireSupportedCurrency(destinationCurrencyCode);
        ExchangeRateService.RateInfo info = exchangeRateService.current(source, target);
        BigDecimal fee = feeFor(safeAmount);
        return new RemitQuoteResponseDTO(null, source, target, null, info.rate(), safeAmount,
                Money.scale(safeAmount.multiply(info.rate())), fee, Money.scale(safeAmount.add(fee)),
                info.effectiveAt(), null);
    }

    // ------------------------------------------------------------------ send

    // Everything that was checked before money moves
    private record Plan(Channel channel, UserModel receiver, AccountsModel from,
                        CrossBorderPayoutService.Payout payout) {
    }

    private record Moved(TransactionModel transaction, RemittanceModel remittance) {
    }

    public RemitResponseDTO send(UUID senderId, RemitRequestDTO req) {
        Optional<TransactionModel> earlier = transactionsServices.findByIdempotencyKey(senderId, req.idempotencyKey());
        if (earlier.isPresent()) {
            return replay(earlier.get(), req);
        }
        UserModel sender = requireUser(senderId);
        FxQuoteModel quote = fxQuoteRepository.findById(req.quoteId())
                .filter(q -> q.getUserId().equals(senderId))
                .orElseThrow(() -> new ResourceNotFoundException("Quote not found. Please get a new exchange rate"));
        Channel channel = channelOf(req.channel());
        TransactionModel draft = newDraft(sender, req, quote, channel);

        Plan plan;
        Moved moved;
        try {
            plan = prepare(sender, req, quote, channel, draft);
            Plan checked = plan;
            // Quote, money movement and remittance record are saved together or not at all
            moved = transactionTemplate.execute(status -> move(sender, req, checked, draft));
        } catch (DataIntegrityViolationException e) {
            entityManager.clear();
            return transactionsServices.findByIdempotencyKey(senderId, req.idempotencyKey())
                    .map(txn -> replay(txn, req))
                    .orElseThrow(() -> e);
        } catch (IllegalArgumentException e) {
            // A request that raced this one may already have used the quote: then answer with that payment
            Optional<TransactionModel> raced = transactionsServices.findByIdempotencyKey(senderId, req.idempotencyKey());
            if (raced.isPresent()) {
                return replay(raced.get(), req);
            }
            transactionRecorder.recordFailure(draft, e.getMessage());
            throw e;
        }

        TransactionModel txn = moved.transaction();
        if (plan.payout() != null) {
            // Called after the debit is committed; a refusal refunds the sender
            txn = crossBorderPayoutService.send(txn, plan.payout());
        }
        return toDTO(moved.remittance(), txn);
    }

    private Plan prepare(UserModel sender, RemitRequestDTO req, FxQuoteModel quote, Channel channel,
                         TransactionModel draft) {
        if (sender.getStatus() != Datatypes.UserStatus.ACTIVE) {
            throw new IllegalArgumentException("Your account is " + sender.getStatus().name().toLowerCase() + " at the moment");
        }
        pinService.requireValid(sender, req.pin());
        requireUsable(quote);
        String country = quote.getDestinationCountryCode();
        countriesServices.requireSupportCountry(country);
        requireCrossBorder(sender, country);
        accountsLimitServices.checkSendLimit(sender, quote.getSourceAmount(), quote.getSourceCurrencyCode());

        UserModel receiver = null;
        CrossBorderPayoutService.Payout payout = null;
        if (channel == Channel.USER) {
            receiver = findReceiver(req);
            draft.setReceiverId(receiver.getId());
            draft.setReceiverName(fullName(receiver));
            draft.setReceiverEmail(receiver.getEmail());
            draft.setReceiverPhoneNumber(receiver.getPhoneNumber());
            if (receiver.getId().equals(sender.getId())) {
                throw new IllegalArgumentException("You cannot send money to yourself");
            }
            if (!country.equalsIgnoreCase(receiver.getCountryCode())) {
                throw new IllegalArgumentException("The recipient is not registered in " + country
                        + ". Please get a new quote for their country");
            }
            if (receiver.getStatus() != Datatypes.UserStatus.ACTIVE) {
                throw new IllegalArgumentException("The recipient cannot receive money at the moment");
            }
            accountsLimitServices.checkReceiveLimit(receiver, quote.getDestinationAmount(),
                    quote.getDestinationCurrencyCode());
        } else {
            payout = preparePayout(sender, req, quote, channel, draft);
        }
        AccountsModel from = accountsServices.checkBalance(
                sender.getId(), quote.getSourceCurrencyCode(), quote.getTotalDebit());
        return new Plan(channel, receiver, from, payout);
    }

    private CrossBorderPayoutService.Payout preparePayout(UserModel sender, RemitRequestDTO req, FxQuoteModel quote,
                                                          Channel channel, TransactionModel draft) {
        boolean bank = channel == Channel.BANK;
        if (req.verificationToken() == null || req.verificationToken().isBlank()) {
            throw new IllegalArgumentException(bank ? "Please verify the account before sending"
                    : "Please verify the wallet before sending");
        }
        DestinationTokenService.Destination dest =
                destinationTokenService.open(sender.getId(), req.verificationToken());
        String country = quote.getDestinationCountryCode();
        if (!channel.name().equals(dest.type()) || !country.equalsIgnoreCase(dest.countryCode())) {
            throw new IllegalArgumentException("Please verify the account again before sending");
        }
        String name = dest.accountName() == null || dest.accountName().isBlank()
                ? req.recipientName() : dest.accountName();
        if (name == null || name.isBlank()) {
            throw new IllegalArgumentException("Enter the recipient's name");
        }
        draft.setReceiverName(name.trim());
        draft.setDestinationIdentifier(DestinationTokenService.mask(dest.accountNumber()));
        if (!bank) {
            draft.setReceiverPhoneNumber(dest.accountNumber());
        }
        String local = currenciesServices.localCurrency(country);
        if (!local.equalsIgnoreCase(quote.getDestinationCurrencyCode())) {
            throw new IllegalArgumentException("Bank and mobile money payouts in " + country + " are made in " + local
                    + ". Please get a new quote in " + local);
        }
        CrossBorderPayoutService.Payout payout = new CrossBorderPayoutService.Payout(
                bank ? Datatypes.PayoutType.BANK : Datatypes.PayoutType.MOBILE_MONEY,
                country, quote.getDestinationCurrencyCode(), dest.destinationId(), dest.destinationCode(),
                dest.accountNumber(), name.trim(), quote.getDestinationAmount(), draft.getPurpose());
        // Refused here, before any money is taken, if the payout cannot be made at all
        crossBorderPayoutService.requireDeliverable(payout);
        return payout;
    }

    // Runs inside one database transaction
    private Moved move(UserModel sender, RemitRequestDTO req, Plan plan, TransactionModel draft) {
        FxQuoteModel quote = fxQuoteRepository.findOwnedForUpdate(req.quoteId(), sender.getId())
                .orElseThrow(() -> new ResourceNotFoundException("Quote not found. Please get a new exchange rate"));
        entityManager.refresh(quote);
        requireUsable(quote);
        quote.setUsedAt(LocalDateTime.now());
        fxQuoteRepository.save(quote);

        TransactionModel txn;
        if (plan.channel() == Channel.USER) {
            AccountsModel to = accountsServices.getOrCreateAccount(plan.receiver(), quote.getDestinationCurrencyCode());
            draft.setDestinationIdentifier(to.getZentag());
            txn = ledgerOperations.transferBetweenAccounts(draft, plan.from().getId(), to.getId());
        } else {
            txn = ledgerOperations.debitForPayout(draft, plan.from().getId());
        }

        RemittanceModel remittance = new RemittanceModel();
        remittance.setSenderId(sender.getId());
        remittance.setReceiverId(txn.getReceiverId());
        remittance.setTransactionId(txn.getId());
        remittance.setIdempotencyKey(req.idempotencyKey().trim());
        remittance.setAmount(quote.getSourceAmount());
        remittance.setSourceCurrencyCode(quote.getSourceCurrencyCode());
        remittance.setDestinationCurrencyCode(quote.getDestinationCurrencyCode());
        remittance.setExchangeRate(quote.getRate());
        remittance.setFee(quote.getFee());
        remittance.setStatus(LedgerOperations.remittanceStatus(txn.getStatus()));
        remittance.setChannel(plan.channel() == Channel.USER ? "wallet" : plan.channel().name().toLowerCase(Locale.ROOT));
        remittance.setRecipientName(txn.getReceiverName());
        remittance.setRecipientPhoneNumber(txn.getReceiverPhoneNumber());
        remittance.setRecipientCountryCode(quote.getDestinationCountryCode());
        remittance.setReference(txn.getInternalReferenceId());
        return new Moved(txn, remittancesRepository.save(remittance));
    }

    private TransactionModel newDraft(UserModel sender, RemitRequestDTO req, FxQuoteModel quote, Channel channel) {
        TransactionModel draft = new TransactionModel();
        draft.setIdempotencyKey(IdempotencyKeys.scoped(sender.getId(), req.idempotencyKey()));
        draft.setInternalReferenceId(Utils.getRandomId("ZR-"));
        draft.setTransactionType(switch (channel) {
            case USER -> Datatypes.TransactionType.P2P_TRANSFER;
            case BANK -> Datatypes.TransactionType.CASH_OUT_BANK;
            case MOBILE_MONEY -> Datatypes.TransactionType.CASH_OUT_MOMO;
        });
        draft.setAmount(quote.getSourceAmount());
        draft.setFeeAmount(quote.getFee());
        draft.setExchangeRate(quote.getRate());
        draft.setRateId(quote.getRateId());
        draft.setSourceCurrencyCode(quote.getSourceCurrencyCode());
        draft.setDestinationCurrencyCode(quote.getDestinationCurrencyCode());
        draft.setDestinationAmount(quote.getDestinationAmount());
        draft.setPurpose(req.purpose() == null || req.purpose().isBlank()
                ? "Cross-border remittance" : req.purpose().trim());
        draft.setSenderId(sender.getId());
        draft.setSenderName(fullName(sender));
        draft.setSenderEmail(sender.getEmail());
        draft.setSenderPhoneNumber(sender.getPhoneNumber());
        draft.setReceiverName(req.recipientName() == null || req.recipientName().isBlank()
                ? "Recipient" : req.recipientName().trim());
        draft.setMetadata(objectMapper.createObjectNode().put("quoteId", quote.getId().toString()));
        return draft;
    }

    private RemitResponseDTO replay(TransactionModel earlier, RemitRequestDTO req) {
        boolean sameQuote = earlier.getMetadata() != null
                && req.quoteId().toString().equals(earlier.getMetadata().path("quoteId").asString(""));
        if (!sameQuote) {
            throw new IllegalArgumentException("This idempotency key was already used for a different payment");
        }
        return remittancesRepository.findByTransactionId(earlier.getId())
                .map(r -> toDTO(r, earlier))
                .orElseThrow(() -> new IllegalArgumentException(
                        "This payment was not completed. Please start it again"));
    }

    // ------------------------------------------------------------------ history

    public List<RemitResponseDTO> history(UUID senderId) {
        List<RemittanceModel> rows = remittancesRepository.findBySenderIdOrderByCreatedAtDesc(senderId);
        Map<UUID, TransactionModel> transactions = transactionRepository
                .findAllById(rows.stream().map(RemittanceModel::getTransactionId).toList()).stream()
                .collect(Collectors.toMap(TransactionModel::getId, Function.identity()));
        return rows.stream()
                .map(r -> toDTO(r, transactions.get(r.getTransactionId())))
                .toList();
    }

    // ------------------------------------------------------------------ helpers

    private void requireUsable(FxQuoteModel quote) {
        if (quote.getUsedAt() != null) {
            throw new IllegalArgumentException("This quote was already used. Please get a new exchange rate");
        }
        if (quote.getExpiresAt().isBefore(LocalDateTime.now())) {
            throw new IllegalArgumentException("This exchange rate has expired. Please get a new one");
        }
    }

    private void requireCrossBorder(UserModel sender, String destinationCountryCode) {
        if (destinationCountryCode.equalsIgnoreCase(sender.getCountryCode())) {
            throw new IllegalArgumentException("The recipient is in the same country as you. "
                    + "Please use the Pay section for payments within your country.");
        }
    }

    private static Channel channelOf(String value) {
        String channel = value == null ? "" : value.trim().toUpperCase(Locale.ROOT);
        return switch (channel) {
            case "USER" -> Channel.USER;
            case "BANK" -> Channel.BANK;
            case "MOBILE_MONEY", "MOMO" -> Channel.MOBILE_MONEY;
            default -> throw new IllegalArgumentException("Channel must be USER, BANK or MOBILE_MONEY");
        };
    }

    private UserModel findReceiver(RemitRequestDTO req) {
        Optional<UserModel> found = Optional.empty();
        if (req.recipientUserId() != null) {
            found = userRepository.findById(req.recipientUserId());
        } else if (req.recipientPhoneNumber() != null && !req.recipientPhoneNumber().isBlank()) {
            found = userRepository.findByPhoneNumber(req.recipientPhoneNumber().trim());
        }
        return found.orElseThrow(() -> new IllegalArgumentException(
                "The recipient is not registered on ZentraPay. Pick their bank or mobile money wallet instead."));
    }

    private UserModel requireUser(UUID userId) {
        return userRepository.findById(userId).orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private BigDecimal feeFor(BigDecimal amount) {
        return amount.multiply(feePercent).divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);
    }

    private static BigDecimal converted(BigDecimal amount, BigDecimal rate) {
        BigDecimal result = amount.multiply(rate).setScale(2, RoundingMode.HALF_UP);
        if (result.signum() <= 0) {
            throw new IllegalArgumentException("This amount is too small to send");
        }
        return result;
    }

    private static String fullName(UserModel user) {
        return user.getFirstName() + " " + user.getLastName();
    }

    private static RemitQuoteResponseDTO toQuoteDTO(FxQuoteModel q) {
        return new RemitQuoteResponseDTO(q.getId(), q.getSourceCurrencyCode(), q.getDestinationCurrencyCode(),
                q.getDestinationCountryCode(), q.getRate(), q.getSourceAmount(), q.getDestinationAmount(),
                q.getFee(), q.getTotalDebit(), q.getRateEffectiveAt(), q.getExpiresAt());
    }

    // The transaction holds the exact amount and the latest status
    private static RemitResponseDTO toDTO(RemittanceModel r, TransactionModel txn) {
        BigDecimal destinationAmount = txn != null && txn.getDestinationAmount() != null
                ? txn.getDestinationAmount()
                : r.getAmount().multiply(r.getExchangeRate()).setScale(2, RoundingMode.HALF_UP);
        String status = txn == null ? r.getStatus() : LedgerOperations.remittanceStatus(txn.getStatus());
        return new RemitResponseDTO(r.getId(), r.getTransactionId(), r.getReference(), r.getRecipientName(),
                r.getRecipientCountryCode(), r.getSourceCurrencyCode(), r.getDestinationCurrencyCode(), r.getAmount(),
                destinationAmount, r.getExchangeRate(), r.getFee(), status, r.getChannel(), r.getCreatedAt());
    }
}
