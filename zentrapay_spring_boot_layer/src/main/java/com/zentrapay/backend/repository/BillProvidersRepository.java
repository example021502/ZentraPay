package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.BillProviderModel;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.UUID;

public interface BillProvidersRepository extends JpaRepository<BillProviderModel, UUID> {

    @Query("""
            SELECT b FROM BillProviderModel b
            WHERE (
                    (:domestic = true AND UPPER(b.countryCode) = :countryCode)
                    OR
                    (:domestic = false AND b.countryCode IS NOT NULL AND UPPER(b.countryCode) <> :countryCode)
                  )
              AND (:query = '' OR
                   LOWER(b.name) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(b.code) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(b.countryCode) LIKE LOWER(CONCAT('%', :query, '%')))
            """)
    List<BillProviderModel> searchBanksByQuery(
            @Param("query") String query,
            @Param("domestic") boolean domestic,
            @Param("countryCode") String countryCode
    );

    BanksModel getBankByNameIgnoreCaseAndCode(String name, String code);
}
