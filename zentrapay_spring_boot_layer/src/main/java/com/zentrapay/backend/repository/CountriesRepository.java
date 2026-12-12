package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.CountriesModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface CountriesRepository extends JpaRepository<CountriesModel, String> {

    Optional<CountriesModel> getCountryByCodeIgnoreCase(String countryCode);

}
