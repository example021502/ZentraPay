package com.zentrapay.backend.repository;

import com.zentrapay.backend.dto.search.UserSearchDTO;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UserRepository extends JpaRepository<UserModel, UUID> {

    boolean existsByEmailIgnoreCase(String email);

    boolean existsByPhoneNumber(String phoneNumber);

    Optional<UserModel> findByEmailIgnoreCase(String email);

    Optional<UserModel> findByPhoneNumber(String phoneNumber);

    Optional<UserModel> findFirstByEmailIgnoreCaseOrPhoneNumber(String email, String phoneNumber);

    @Query("SELECT u.id FROM UserModel u WHERE u.userType = :userType")
    List<UUID> getUserIdsByUserType(@Param("userType") Datatypes.UserType userType);

    // Contact search: one row per user, shown with the tag of their default account
    @Query("""
            SELECT new com.zentrapay.backend.dto.search.UserSearchDTO(
                u.id, u.countryCode, u.firstName, u.lastName, u.phoneNumber, a.zentag, u.userType)
            FROM UserModel u, AccountsModel a
            WHERE a.userId = u.id AND a.isDefault = true
              AND (LOWER(u.firstName) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(u.lastName) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(a.zentag) LIKE LOWER(CONCAT('%', :query, '%'))
                OR u.phoneNumber LIKE CONCAT('%', :query, '%'))
              AND UPPER(u.countryCode) = UPPER(:countryCode)
              AND u.id <> :userId
              AND u.status = com.zentrapay.backend.services.common.Datatypes.UserStatus.ACTIVE
            """)
    List<UserSearchDTO> searchByQueryAndCountryCode(@Param("query") String query,
                                                    @Param("countryCode") String countryCode,
                                                    @Param("userId") UUID userId);

    @Query("""
            SELECT new com.zentrapay.backend.dto.search.UserSearchDTO(
                u.id, u.countryCode, u.firstName, u.lastName, u.phoneNumber, a.zentag, u.userType)
            FROM UserModel u, AccountsModel a
            WHERE a.userId = u.id AND a.isDefault = true
              AND u.id = :receiverId
              AND UPPER(u.countryCode) = UPPER(:countryCode)
              AND u.status = :status
            """)
    Optional<UserSearchDTO> getContactByIdAndCountryCode(@Param("receiverId") UUID receiverId,
                                                         @Param("countryCode") String countryCode,
                                                         @Param("status") Datatypes.UserStatus status);

    @Query("""
            SELECT new com.zentrapay.backend.dto.search.UserSearchDTO(
                u.id, u.countryCode, u.firstName, u.lastName, u.phoneNumber, a.zentag, u.userType)
            FROM UserModel u, AccountsModel a
            WHERE a.userId = u.id AND a.isDefault = true
              AND (LOWER(u.firstName) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(u.lastName) LIKE LOWER(CONCAT('%', :query, '%'))
                OR LOWER(a.zentag) LIKE LOWER(CONCAT('%', :query, '%'))
                OR u.phoneNumber LIKE CONCAT('%', :query, '%'))
              AND UPPER(u.countryCode) <> UPPER(:countryCode)
              AND UPPER(u.countryCode) IN :supportedCountries
              AND u.id <> :userId
              AND u.status = com.zentrapay.backend.services.common.Datatypes.UserStatus.ACTIVE
            """)
    List<UserSearchDTO> searchByQueryOutsideCountry(@Param("query") String query,
                                                    @Param("countryCode") String countryCode,
                                                    @Param("supportedCountries") List<String> supportedCountries,
                                                    @Param("userId") UUID userId);
}
