package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.CountriesModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

// Keyed by the ISO country code
public interface CountriesRepository extends JpaRepository<CountriesModel, String> {

    Optional<CountriesModel> findByCodeIgnoreCase(String code);

    List<CountriesModel> findByActiveTrueOrderByName();

    boolean checkExistsByCodeAndActiveTrue(String countryCode);
}
