package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.AccountsModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface AccountsRepository extends JpaRepository<AccountsModel, UUID> {

    Optional<AccountsModel> findByUserIdAndCurrencyCodeIgnoreCase(UUID userId, String currencyCode);

    List<AccountsModel> getAllByUserId(UUID userId);


    @Query("""
            SELECT a FROM AccountsModel a WHERE
            a.userId = :userId AND a.isDefault = true
            AND status = :status
            """)
    Optional<AccountsModel> getAccountByUserIdAndIsDefaultTrue(UUID userId, Datatypes.AccountStatus status);

    boolean existsByUserIdAndStatus(UUID userId, Datatypes.AccountStatus status);


    // Comment: Atomically deducts amount only when wallet is ACTIVE and balance is sufficient, returning the new balance
    @Query(
            value = """
                    UPDATE accounts
                    SET balance = balance - :amount,
                        updated_at = NOW()
                    WHERE id = :accountId
                      AND status = 'ACTIVE'
                      AND balance >= :amount
                    RETURNING balance
                    """,
            nativeQuery = true
    )
    Optional<BigDecimal> debit(
            @Param("accountId") UUID accountId,
            @Param("amount") BigDecimal amount
    );

    // Comment: Atomically adds amount only when wallet is ACTIVE, returning the new balance (or empty if missing/inactive)
    @Query(
            value = """
                    UPDATE accounts
                    SET balance = balance + :amount,
                        updated_at = NOW()
                    WHERE id = :accountId
                      AND status = 'ACTIVE'
                    RETURNING balance
                    """,
            nativeQuery = true
    )
    Optional<BigDecimal> credit(
            @Param("accountId") UUID accountId,
            @Param("amount") BigDecimal amount
    );
}
