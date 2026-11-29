package com.zentrapay.backend.service.gateway;

import com.zentrapay.backend.dto.gateway.NewCryptoAccountResponseDTO;
import com.zentrapay.backend.entity.GatewayCustomerModel;
import com.zentrapay.backend.entity.GatewayModel;
import com.zentrapay.backend.entity.GatewayRecipientsModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.PaymentGatewayException;
import com.zentrapay.backend.repository.GatewayCustomerRepository;
import com.zentrapay.backend.repository.GatewayRecipientsRepository;
import com.zentrapay.backend.repository.GatewayRepository;
import com.zentrapay.backend.service.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.UUID;

// Which gateways are used, and the records (customers, recipients) each gateway needs from us
@Slf4j
@Service
@RequiredArgsConstructor
public class GatewayServices {

    // National payments: Paystack first, Flutterwave only if Paystack fails. Onafriq is never national.
    public static final List<Datatypes.Gateway> NATIONAL_ORDER =
            List.of(Datatypes.Gateway.PAYSTACK, Datatypes.Gateway.FLUTTERWAVE);

    private final GatewayRepository gatewayRepository;
    private final GatewayCustomerRepository gatewayCustomerRepository;
    private final GatewayRecipientsRepository gatewayRecipientsRepository;
    private final PaystackServices paystackServices;
    private final FlutterwaveServices flutterwaveServices;

    // A gateway is used unless its row in the gateways table switches it off
    public boolean isEnabled(Datatypes.Gateway gateway) {
        return gatewayRepository.findByNameIgnoreCase(gateway.name())
                .map(GatewayModel::isActive)
                .orElse(true);
    }

    public List<Datatypes.Gateway> nationalGateways() {
        return NATIONAL_ORDER.stream().filter(this::isEnabled).toList();
    }

    // Our id for the gateway, if it is registered
    public UUID idOf(Datatypes.Gateway gateway) {
        return gatewayRepository.findByNameIgnoreCase(gateway.name())
                .map(GatewayModel::getId)
                .orElse(null);
    }

    public GatewayCustomerModel getOrCreateCustomer(UserModel user, Datatypes.Gateway gateway) {
        return gatewayCustomerRepository.findFirstByUserIdAndGatewayAndActiveTrue(user.getId(), gateway)
                .orElseGet(() -> {
                    String code = switch (gateway) {
                        case PAYSTACK -> paystackCustomerCode(user);
                        case FLUTTERWAVE -> flutterwaveServices.createCustomer(
                                user.getEmail(), user.getFirstName(), user.getLastName(), user.getPhoneNumber());
                        case ONAFRIQ ->
                                throw new PaymentGatewayException("Customers are not registered on Onafriq here");
                    };
                    GatewayCustomerModel customer = new GatewayCustomerModel();
                    customer.setUserId(user.getId());
                    customer.setName(user.getFirstName() + " " + user.getLastName());
                    customer.setGateway(gateway);
                    customer.setEmail(user.getEmail());
                    customer.setPhoneNumber(user.getPhoneNumber());
                    customer.setGatewayCustomerCode(code);
                    customer.setActive(true);
                    return gatewayCustomerRepository.save(customer);
                });
    }

    private String paystackCustomerCode(UserModel user) {
        try {
            return paystackServices.createCustomer(
                    user.getEmail(), user.getFirstName(), user.getLastName(), user.getPhoneNumber());
        } catch (PaymentGatewayException e) {
            if (e.isOutcomeUnknown()) {
                throw e;
            }
            // Refused usually means the customer exists already
            return paystackServices.fetchCustomer(user.getEmail());
        }
    }

    // Paystack pays out to a "recipient" that has to exist there first. Registering one moves no money.
    public String paystackRecipientCode(UUID userId, Datatypes.PayoutType payoutType, String countryCode,
                                        String institutionName, String institutionCode, String currency,
                                        String accountNumber, String accountName) {
        return gatewayRecipientsRepository
                .findFirstByUserIdAndGatewayAndInstitutionCodeAndAccountIdentifierAndCurrency(
                        userId, Datatypes.Gateway.PAYSTACK, institutionCode, accountNumber, currency)
                .map(GatewayRecipientsModel::getGatewayRecipientCode)
                .orElseGet(() -> {
                    String railType = paystackRailType(payoutType, countryCode);
                    String code = paystackServices.createRecipient(
                            railType, accountName, accountNumber, institutionCode, currency);
                    GatewayRecipientsModel recipient = new GatewayRecipientsModel();
                    recipient.setUserId(userId);
                    recipient.setGateway(Datatypes.Gateway.PAYSTACK);
                    recipient.setPayoutType(payoutType);
                    recipient.setRailType(railType);
                    recipient.setInstitutionName(institutionName);
                    recipient.setInstitutionCode(institutionCode);
                    recipient.setCurrency(currency);
                    recipient.setAccountIdentifier(accountNumber);
                    recipient.setAccountName(accountName);
                    recipient.setGatewayRecipientCode(code);
                    gatewayRecipientsRepository.save(recipient);
                    return code;
                });
    }

    // Paystack's name for the destination type in each country
    static String paystackRailType(Datatypes.PayoutType payoutType, String countryCode) {
        if (payoutType == Datatypes.PayoutType.MOBILE_MONEY) {
            return "mobile_money";
        }
        return switch (countryCode == null ? "" : countryCode.toUpperCase()) {
            case "GH" -> "ghipss";
            case "ZA" -> "basa";
            case "KE" -> "kepss";
            default -> "nuban";
        };
    }

    /**
     * TO BE IMPLEMENTED LATER...
     * CRYPTO ACCOUNTS CREATION AND MANAGEMENT HERE....
     *
     */
    public NewCryptoAccountResponseDTO createNewCryptoAccount() {
        try {
            throw new RuntimeException("Crypto accounts are not supported yet.");
        } catch (Exception e) {
            log.info("===== CRYPTO ACCOUNT CREATION FAILED.... =====");
            log.info("===== {} =====", e.getMessage());
        }
        return null;
    }
}
