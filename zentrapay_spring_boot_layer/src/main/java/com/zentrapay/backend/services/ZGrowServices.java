package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.zgrow.*;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
@Transactional
public class ZGrowServices {

    private final UserRepository userRepository;

    // Rewards
    @Transactional(readOnly = true)
    public List<RewardsDTO> listRewards() {
        return List.of();
    }

    // Tutorials
    @Transactional(readOnly = true)
    public List<TutorialsDTO> listTutorials() {
        return List.of();
    }

    // Challenges
    @Transactional(readOnly = true)
    public List<ChallengesResponseDTO> listActiveChallenges() {
        return List.of();
    }

    @Transactional(readOnly = true)
    public List<ChallengesResponseDTO> listActiveChallengesByCategory(Datatypes.ChallengeCategory category) {
        return List.of();
    }

    @Transactional(readOnly = true)
    public List<UUID> listDeclinedChallengeIds(UUID userId) {
        return List.of();
    }

    @Transactional(readOnly = true)
    public ChallengesResponseDTO getChallenge(UUID challengeId) {
        return null;
    }

    @Transactional
    public UserChallengesResponseDTO enroll(UUID userId, UUID challengeId, BigDecimal targetAmount) {
        return null;
    }

    @Transactional
    public UserChallengesResponseDTO logProgress(UUID userId, UUID userChallengeId, BigDecimal amount) {
        return null;
    }

    @Transactional
    public String decline(UUID userId, UUID challengeId) {
        return null;
    }

    @Transactional(readOnly = true)
    public List<UserChallengesResponseDTO> listMyChallenges(UUID userId) {
        return List.of();
    }

    @Transactional(readOnly = true)
    public UserChallengesResponseDTO getMyChallenge(UUID userId, UUID userChallengeId) {
        return null;
    }

    // Savings
    @Transactional(readOnly = true)
    public List<SavingsSummaryDTO> getSavingsSummary(UUID userId) {
        return List.of();
    }

    // Sources
    @Transactional(readOnly = true)
    public List<SourceDTO> getSources() {
        return List.of();
    }
}