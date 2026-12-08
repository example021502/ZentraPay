package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.ChallengesModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface ChallengesRepository extends JpaRepository<ChallengesModel, UUID> {

    List<ChallengesModel> findByActiveTrue();

    List<ChallengesModel> findByActiveTrueAndCategory(Datatypes.ChallengeCategory category);
}
