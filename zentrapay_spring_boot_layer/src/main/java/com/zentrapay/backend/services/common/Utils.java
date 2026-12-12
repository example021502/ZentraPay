package com.zentrapay.backend.services.common;

import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.services.users.UsersServices;
import lombok.RequiredArgsConstructor;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.Locale;
import java.util.UUID;

@RequiredArgsConstructor
public class Utils {

    public static String getInternalReferencePrefix = "TRANSFER_INT_";
    public static String CurrencyConversionPrefix = "CONV_";
    public static String zentrapayReferencePrefix = "TRANSFER_EXT_";
    private static UsersServices usersServices;

    public static String normalizeCurrency(String c) {
        return c.toUpperCase(Locale.ROOT);
    }

    public static void checkUserExistenceByUserId(UUID userId) {
        UserModel u = usersServices.userFor(userId);
        if (u == null) {
            throw new ResourceNotFoundException("User not found.");
        }
    }

    ;

    public static String getZentag(String currencyCode, String phoneNumber) {
        return phoneNumber + "_" + currencyCode + "@zentrapay";
    }

    public static BigDecimal money(BigDecimal amount) {
        return amount.setScale(4, RoundingMode.HALF_UP);
    }

    public static String getEntryId() {
        return NanoIdGenerator.generate("ENT_", 10);
    }

    public static String getRandomId(String prefix) {
        return NanoIdGenerator.generate(prefix, 10);
    }

    // generate a random id
    public static String getId(String prefix) {
        String string = UUID.randomUUID().toString().toLowerCase();
        return prefix + "_" + string.substring(string.length() - 10);
    }

    // True when the user is the receiver of this transaction
    public static boolean isDebit(UUID senderId, UUID userId) {
        return userId.equals(senderId);
    }

    public static String getSignedAmount(UUID senderId, UUID userId, String sourceCurrencyCode, String destinationCurrencyCode, BigDecimal sourceAmount, BigDecimal destinationAmount) {
        boolean isDebit = isDebit(senderId, userId);
        String sign = isDebit ? "-" : "+";
        // Credits arrive in the destination currency; debits leave in the
        // source currency (identical for wallet-to-wallet, differs for FX).
        String currencyCode = isDebit
                ? sourceCurrencyCode
                : destinationCurrencyCode;
        // A credit is what the receiver actually got (destination amount), a debit is what the sender paid
        BigDecimal amount = isDebit ? sourceAmount : destinationAmount;
        return sign + currencyCode + " " + (amount != null ? amount.setScale(2, java.math.RoundingMode.HALF_UP).toPlainString() : "0.00");
    }

    public static Datatypes.TransactionDirection getDirection(UUID userId, UUID senderId) {
        if (userId.equals(senderId)) {
            return Datatypes.TransactionDirection.OUTBOUND;
        }
        return Datatypes.TransactionDirection.INBOUND;
    }

    // Rejects documents that expire earlier than one month from today
    public static void validateDocumentExpiry(LocalDate expiryDate, LocalDate currentDate) {
        // Reject missing expiry dates if expiry is required for the document type
        if (expiryDate == null) {
            throw new IllegalArgumentException("Document expiry date is required.");
        }

        LocalDate minimumValidDate = currentDate.plusMonths(1);

        // Reject if expiryDate is on/before currentDate.plusMonths(1), i.e., less than 1 month remaining
        if (!expiryDate.isAfter(minimumValidDate)) {
            throw new IllegalArgumentException(
                    "Document must be valid for more than one month (minimum required expiry: "
                            + minimumValidDate + ")."
            );
        }
    }

}