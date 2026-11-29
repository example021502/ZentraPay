package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.RewardsModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface RewardsRepository extends JpaRepository<RewardsModel, UUID> {
}
