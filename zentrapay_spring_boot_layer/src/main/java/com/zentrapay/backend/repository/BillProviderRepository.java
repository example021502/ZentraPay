package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.BillProviderModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface BillProviderRepository extends JpaRepository<BillProviderModel, UUID> {

    List<BillProviderModel> findByCountryCodeIgnoreCaseAndActiveTrueOrderByName(String countryCode);

    List<BillProviderModel> findByCode(String code);

    Optional<BillProviderModel> findFirstByCodeAndChannelCodeAndGateway(String code, String channelCode, Datatypes.Gateway gateway);

    List<BillProviderModel> findByGatewayAndCountryCodeIgnoreCase(Datatypes.Gateway gateway, String countryCode);

    @Query("""
            SELECT p FROM BillProviderModel p
            WHERE (LOWER(p.name) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(p.code) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(p.categoryCode) LIKE LOWER(CONCAT('%', :query, '%')))
              AND UPPER(p.countryCode) = UPPER(:countryCode)
              AND p.active = true
            ORDER BY p.name
            """)
    List<BillProviderModel> getMatchedBillProviders(@Param("query") String query,
                                                    @Param("countryCode") String countryCode);
}
