package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UsersRepository extends JpaRepository<UserModel, UUID> {

    boolean existsByEmailIgnoreCase(String email);

    boolean existsByPhoneNumber(String phoneNumber);

    Optional<UserModel> findByEmailIgnoreCase(String email);

    Optional<UserModel> findByPhoneNumber(String phoneNumber);

    Optional<UserModel> findFirstByEmailIgnoreCaseOrPhoneNumber(String email, String phoneNumber);

    /// SEARCHING CONTACTS....
    @Query("""
            SELECT u FROM UserModel u
            WHERE (
                    (:domestic = true AND UPPER(u.countryCode) = :countryCode)
                    OR
                    (:domestic = false AND u.countryCode IS NOT NULL AND UPPER(u.countryCode) <> :countryCode)
                  )
              AND (:query = '' OR
                   LOWER(u.firstName) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(u.lastName) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(u.countryCode) LIKE LOWER(CONCAT('%', :query, '%')) OR
                   LOWER(u.phoneNumber) LIKE LOWER(CONCAT('%', :query, '%')))
            """)
    List<UserModel> searchAppUsersByQuery(
            @Param("query") String query,
            @Param("domestic") boolean domestic,
            @Param("countryCode") String countryCode
    );

}
