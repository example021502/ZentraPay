package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.entity.MobileMoneyProvidersModel;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.UUID;

public interface MobileMoneyProviderRepository extends JpaRepository<MobileMoneyProvidersModel, UUID> {

    @Query("""
            SELECT m FROM MobileMoneyProvidersModel m
            WHERE (
                    (:domestic = true AND UPPER(m.countryCode) = :countryCode)
                    OR
                    (:domestic = false AND m.countryCode IS NOT NULL AND UPPER(m.countryCode) <> :countryCode)
                  )
              AND (:query = '' OR
                   LOWER(m.name) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(m.code) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(m.countryCode) LIKE LOWER(CONCAT('%', :query, '%')))
            """)
    List<MobileMoneyProvidersModel> searchProviderByQuery(
            @Param("query") String query,
            @Param("domestic") boolean domestic,
            @Param("countryCode") String countryCode
    );

    MobileMoneyProvidersModel getProviderByNameIgnoreCaseAndCode(String name, String code);
}
