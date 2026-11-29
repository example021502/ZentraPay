package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.SupportedIdentityTypesModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface SupportedIdentitiesRepository extends JpaRepository<SupportedIdentityTypesModel, Integer> {

    List<SupportedIdentityTypesModel> findByCountryCodeIgnoreCase(String countryCode);
}
