package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.dto.search.UserSearchDTO;
import com.zentrapay.backend.service.gateway.GatewayServices;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UserRepository extends JpaRepository<UserModel, UUID> {
    //    get user country code for fetching supported currencies for user's country
    boolean existsByEmailOrPhoneNumber(@Param("email") String email, @Param("phoneNumber") String phoneNumber);

    //    check if user exist in the database by email or phone number for loging in
    @Query("SELECT u FROM UserModel u WHERE u.email = :email OR u.phoneNumber = :phoneNumber")
    Optional<UserModel> findByEmailOrPhoneNumber(@Param("email") String email, @Param("phoneNumber") String phoneNumber);

    //    checking if the email exist for account creation
    boolean existsByEmail(String email);

    //    checking if phone number exist for account creation
    boolean existsByPhoneNumber(String phoneNumber);

    Optional<UserModel> getUserByUserIdOrFirstNameIgnoreCaseAndLastNameIgnoreCaseOrEmailIgnoreCaseOrPhoneNumberAndUserType(
            @Param("userId") UUID userId,
            @Param("firstName") String firstName,
            @Param("lastName") String lastName,
            @Param("email") String email,
            @Param("phoneNumber") String phoneNumber,
            @Param("userType") Datatypes.UserType userType
    );

    //  getting the user details ======
    Optional<UserModel> getUserByUserId(@Param("userId") UUID userId);

    @Query("SELECT u.id FROM UserModel u WHERE u.userType=:userType")
    List<UUID> getUserIdsByUserType(@Param("userType") Datatypes.UserType userType);

    @Query("SELECT u.kycTier FROM UserModel u WHERE u.ud =:userId")
    short getKycTier(UUID userId);

    //  getting the users matched contacts
    @Query("""
                SELECT new com.zentrapay.backend.dto.search.UserSearchDTO(
                    u.userId,
                    u.countryCode,
                    u.firstName,
                    u.lastName,
                    u.phoneNumber,
                    fa.zentag,
                    u.userType
                )
                FROM FiatAccountModel fa
                JOIN FiatWalletModel w ON fa.walletId = w.walletId
                JOIN UserModel u ON w.userId = u.userId
                WHERE (LOWER(u.firstName) LIKE LOWER(CONCAT('%', :query, '%'))
                   OR LOWER(u.lastName) LIKE LOWER(CONCAT('%', :query, '%'))
                   OR LOWER(fa.zentag) LIKE LOWER(CONCAT('%', :query, '%'))
                   OR u.phoneNumber LIKE CONCAT('%', :query, '%'))
                  AND LOWER(u.countryCode) = LOWER(:countryCode)
                  AND u.userId != :userId
                  AND u.status = com.zentrapay.backend.service.common.Datatypes.UserStatus.ACTIVE
            """)
    List<UserSearchDTO> searchByQueryAndCountryCode(
            @Param("query") String query,
            @Param("countryCode") String countryCode,
            @Param("userId") UUID userId
    );

    @Query("""
            SELECT new com.zentrapay.backend.dto.search.UserSearchDTO(
                    u.userId,
                    u.countryCode,
                    u.firstName,
                    u.lastName,
                    u.phoneNumber,
                    fa.zentag,
                    u.userType
            ) FROM FiatAccountModel fa
            JOIN FiatWalletModel w ON fa.walletId = w.walletId
            JOIN UserModel u ON w.userId = u.userId
            WHERE u.userId = :query
            AND LOWER(u.countryCode) = :countryCode AND u.status = :status
            """)
    Optional<UserSearchDTO> getContactByQueryAndCountryCode(
            @Param("query") UUID query,
            @Param("countryCode") String countryCode,
            @Param("status") Datatypes.UserStatus status
    );

    @Query("SELECT u FROM UserModel u WHERE u.phoneNumber = :phoneNumber")
    Optional<UserModel> findByPhoneNumber(@Param("phoneNumber") String phoneNumber);

    // ZRemit: users in OTHER countries that we support (cross-border recipients)
    @Query("""
                SELECT new com.zentrapay.backend.dto.search.UserSearchDTO(
                    u.userId,
                    u.countryCode,
                    u.firstName,
                    u.lastName,
                    u.phoneNumber,
                    fa.zentag,
                    u.userType
                )
                FROM FiatAccountModel fa
                JOIN FiatWalletModel w ON fa.walletId = w.walletId
                JOIN UserModel u ON w.userId = u.userId
                WHERE (LOWER(u.firstName) LIKE LOWER(CONCAT('%', :query, '%'))
                   OR LOWER(u.lastName) LIKE LOWER(CONCAT('%', :query, '%'))
                   OR LOWER(fa.zentag) LIKE LOWER(CONCAT('%', :query, '%'))
                   OR u.phoneNumber LIKE CONCAT('%', :query, '%'))
                  AND LOWER(u.countryCode) <> LOWER(:countryCode)
                  AND UPPER(u.countryCode) IN (:supportedCountries)
                  AND u.userId != :userId
                  AND u.status = com.zentrapay.backend.service.common.Datatypes.UserStatus.ACTIVE
            """)
    List<UserSearchDTO> searchByQueryOutsideCountry(
            @Param("query") String query,
            @Param("countryCode") String countryCode,
            @Param("supportedCountries") List<String> supportedCountries,
            @Param("userId") UUID userId
    );
}
