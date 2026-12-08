package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.BanksModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

// The same bank is listed once per gateway; it is matched across gateways by its name
public interface BanksRepository extends JpaRepository<BanksModel, UUID> {

    Optional<BanksModel> findFirstByCodeIgnoreCaseAndCountryCodeIgnoreCase(String code, String countryCode);

    Optional<BanksModel> findFirstByCodeIgnoreCaseAndGatewayAndCountryCodeIgnoreCase(
            String code, Datatypes.Gateway gateway, String countryCode);

    Optional<BanksModel> findFirstByGatewayAndCountryCodeIgnoreCaseAndNameIgnoreCase(
            Datatypes.Gateway gateway, String countryCode, String name);

    Optional<BanksModel> getBankByCodeAndNameIgnoreCase(String code, String name);

    List<BanksModel> findByGatewayAndCountryCodeIgnoreCase(Datatypes.Gateway gateway, String countryCode);

    List<BanksModel> findByCountryCodeIgnoreCaseOrderByName(String countryCode);

    @Query("""
            SELECT b FROM BanksModel b
            WHERE (LOWER(b.name) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(b.code) LIKE LOWER(CONCAT('%', :query, '%')))
              AND UPPER(b.countryCode) = UPPER(:countryCode)
              AND b.active = com.zentrapay.backend.services.common.Datatypes.AccountStatus.ACTIVE
            ORDER BY b.name
            """)
    List<BanksModel> getMatchedBanks(@Param("query") String query, @Param("countryCode") String countryCode);

    @Query("""
            SELECT b FROM BanksModel b
            WHERE (LOWER(b.name) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(b.countryCode) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(b.code) LIKE LOWER(CONCAT('%', :query, '%')))
              AND UPPER(b.countryCode) <> UPPER(:countryCode)
              AND UPPER(b.countryCode) IN :supportedCountries
              AND b.active = com.zentrapay.backend.services.common.Datatypes.AccountStatus.ACTIVE
            ORDER BY b.name
            """)
    List<BanksModel> getMatchedBanksOutsideCountry(@Param("query") String query,
                                                   @Param("countryCode") String countryCode,
                                                   @Param("supportedCountries") List<String> supportedCountries);
}
