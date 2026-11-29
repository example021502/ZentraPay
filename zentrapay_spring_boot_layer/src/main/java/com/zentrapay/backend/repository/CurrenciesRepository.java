package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.CurrenciesModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

// Keyed by the ISO currency code
public interface CurrenciesRepository extends JpaRepository<CurrenciesModel, String> {

    Optional<CurrenciesModel> findByCodeIgnoreCase(String code);

    List<CurrenciesModel> findByActiveTrueOrderByCode();
}
