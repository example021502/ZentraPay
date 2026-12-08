package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.AccountsModel;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface AccountsRepository extends JpaRepository<AccountsModel, UUID> {

    List<AccountsModel> findByUserIdOrderByCreatedAtAsc(UUID userId);

    Optional<AccountsModel> findByUserIdAndCurrencyCode(UUID userId, String currencyCode);

    Optional<AccountsModel> findByZentagIgnoreCase(String zentag);

    boolean existsByUserIdAndCurrencyCode(UUID userId, String currencyCode);

    @Query("SELECT a.currencyCode FROM AccountsModel a WHERE a.userId = :userId")
    List<String> getCurrencyCodesByUserId(@Param("userId") UUID userId);

    // Row lock held until the surrounding transaction ends: every balance change goes through this
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT a FROM AccountsModel a WHERE a.id = :accountId")
    Optional<AccountsModel> findByIdForUpdate(@Param("accountId") UUID accountId);

    Optional<AccountsModel> getAccountByUserIdAndCurrencyCode(UUID userId, String currencyCode);

    Optional<AccountsModel> getAccountByUserIdAndCurrencyCodeAndZentag(UUID userId, String currencyCode, String zentag);

    @Query(
            value = """
                    UPDATE accounts
                    SET balance = balance - :amount
                    WHERE id = :accountId
                      AND balance >= :amount
                    RETURNING balance
                    """,
            nativeQuery = true
    )
    BigDecimal debit(
            @Param("accountId") UUID accountId,
            @Param("amount") BigDecimal amount
    );

    @Query(
            value = """
                    UPDATE accounts
                    SET balance = balance + :amount
                    WHERE id = :accountId
                    RETURNING balance
                    """,
            nativeQuery = true
    )
    BigDecimal credit(
            @Param("accountId") UUID accountId,
            @Param("amount") BigDecimal amount
    );
}
