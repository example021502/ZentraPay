package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.GatewayModel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface GatewayRepository extends JpaRepository<GatewayModel, UUID> {

    Optional<GatewayModel> findByNameIgnoreCase(String name);
}
