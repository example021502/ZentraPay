package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.CardsModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface CardsRepository extends JpaRepository<CardsModel, UUID> {
}
