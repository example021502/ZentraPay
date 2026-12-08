package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.TransactionsFeesModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

// Keyed by the ISO country code
public interface TransactionsFeesRepository extends JpaRepository<TransactionsFeesModel, UUID> {

}
