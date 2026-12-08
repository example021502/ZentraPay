package com.zentrapay.backend.services.zgrow;

import com.zentrapay.backend.dto.accounts.SourceDTO;
import com.zentrapay.backend.dto.zgrow.*;
import com.zentrapay.backend.entity.*;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.*;
import com.zentrapay.backend.services.common.Datatypes;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.util.*;

/**
 * ZGrow: rewards, tutorials, savings challenges and the user's own enrolments.
 * <p>
 * Challenge progress is what the user reports; it moves no money and does not count as savings.
 * The savings figures come from the savings goals, where money really moves.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ZGrowServices {

    private final RewardsRepository rewardsRepository;
    private final TutorialsRepository tutorialsRepository;
    private final ChallengesRepository challengesRepository;
    private final UserChallengesRepository userChallengesRepository;
    private final DeclinedChallengesRepository declinedChallengesRepository;
    private final UserGamificationSettingsRepository gamificationSettingsRepository;
    private final SavingsGoalRepository savingsGoalRepository;

    @Transactional(readOnly = true)
    public List<RewardsDTO> listRewards() {
        // Inactive rewards are never offered to the user
        return rewardsRepository.findAll().stream()
                .filter(r -> Boolean.TRUE.equals(r.getIsActive()))
                .map(r -> new RewardsDTO(
                        r.getId(),
                        r.getRewardType(),
                        r.getTitle(),
                        r.getDescription(),
                        r.getWorth(),
                        r.getCurrencyCode(),
                        r.getIsActive(),
                        r.getCreatedAt(),
                        r.getUpdatedAt()))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<TutorialsDTO> listTutorials() {
        return tutorialsRepository.findAll().stream()
                .map(t -> new TutorialsDTO(
                        t.getId(),
                        t.getTitle(),
                        t.getType(),
                        t.getDescription(),
                        t.getVideoUrl(),
                        t.getThumbnailUrl(),
                        t.getDurationSeconds(),
                        t.getIsActive(),
                        t.getCreatedAt(),
                        t.getUpdatedAt()))
                .toList();
    }

    // ------------------------------------------------------------ challenge catalogue

    @Transactional(readOnly = true)
    public List<ChallengesResponseDTO> listActiveChallenges() {
        return challengesRepository.findByActiveTrue().stream()
                .map(ChallengeMapper::toChallengeResponseDTO)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<ChallengesResponseDTO> listActiveChallengesByCategory(Datatypes.ChallengeCategory category) {
        return challengesRepository.findByActiveTrueAndCategory(category).stream()
                .map(ChallengeMapper::toChallengeResponseDTO)
                .toList();
    }

    @Transactional(readOnly = true)
    public ChallengesResponseDTO getChallenge(UUID challengeId) {
        return ChallengeMapper.toChallengeResponseDTO(requireChallenge(challengeId));
    }

    @Transactional(readOnly = true)
    public List<UUID> listDeclinedChallengeIds(UUID userId) {
        return declinedChallengesRepository.findByUserId(userId).stream()
                .map(DeclinedChallengesModel::getChallengeId)
                .toList();
    }

    // ------------------------------------------------------------ enrolment

    /**
     * Enrols the user. {@code targetAmount} is the user's own target and may be left out, in which case the
     * challenge is open-ended and runs for its duration.
     */
    @Transactional
    public UserChallengesResponseDTO enroll(UUID userId, UUID challengeId, BigDecimal targetAmount) {
        ChallengesModel challenge = requireChallenge(challengeId);
        if (!Boolean.TRUE.equals(challenge.getActive())) {
            throw new IllegalStateException("This challenge is no longer active");
        }
        // One enrolment per user and challenge (unique constraint)
        if (userChallengesRepository.findByUserIdAndChallengeId(userId, challengeId).isPresent()) {
            throw new IllegalStateException("You have already joined this challenge");
        }

        LocalDateTime now = LocalDateTime.now();
        UserChallengesModel enrollment = UserChallengesModel.builder()
                .userId(userId)
                .challenge(challenge)
                .status(Datatypes.ChallengeStatus.IN_PROGRESS)
                .currentAmount(BigDecimal.ZERO)
                .targetAmount(targetAmount == null ? BigDecimal.ZERO : targetAmount)
                .startedAt(now)
                .endsAt(now.plusDays(challenge.getDurationDays()))
                .build();
        UserChallengesModel saved = userChallengesRepository.save(enrollment);

        // Joining after an earlier decline re-opens the challenge
        declinedChallengesRepository.findByUserIdAndChallengeId(userId, challengeId)
                .ifPresent(declinedChallengesRepository::delete);

        return ChallengeMapper.toUserChallengeResponseDTO(saved);
    }

    @Transactional(readOnly = true)
    public List<UserChallengesResponseDTO> listMyChallenges(UUID userId) {
        return userChallengesRepository.findByUserId(userId).stream()
                .map(ChallengeMapper::toUserChallengeResponseDTO)
                .toList();
    }

    @Transactional(readOnly = true)
    public UserChallengesResponseDTO getMyChallenge(UUID userId, UUID userChallengeId) {
        return ChallengeMapper.toUserChallengeResponseDTO(requireOwnedEnrollment(userId, userChallengeId));
    }

    @Transactional
    public UserChallengesResponseDTO logProgress(UUID userId, UUID userChallengeId, BigDecimal amount) {
        UserChallengesModel enrollment = requireOwnedEnrollment(userId, userChallengeId);
        if (enrollment.getStatus() != Datatypes.ChallengeStatus.IN_PROGRESS) {
            throw new IllegalStateException("This challenge is no longer in progress");
        }
        if (LocalDateTime.now().isAfter(enrollment.getEndsAt())) {
            throw new IllegalStateException("This challenge has already ended");
        }

        BigDecimal current = enrollment.getCurrentAmount() == null ? BigDecimal.ZERO : enrollment.getCurrentAmount();
        BigDecimal total = current.add(amount);
        enrollment.setCurrentAmount(total);
        if (enrollment.getTargetAmount().signum() > 0 && total.compareTo(enrollment.getTargetAmount()) >= 0) {
            enrollment.setStatus(Datatypes.ChallengeStatus.COMPLETED);
            enrollment.setCompletedAt(LocalDateTime.now());
        }
        return ChallengeMapper.toUserChallengeResponseDTO(userChallengesRepository.save(enrollment));
    }

    // Drops any enrolment and records the opt-out; the challenge can be joined again later
    @Transactional
    public void decline(UUID userId, UUID challengeId) {
        requireChallenge(challengeId);
        userChallengesRepository.findByUserIdAndChallengeId(userId, challengeId)
                .ifPresent(userChallengesRepository::delete);
        if (declinedChallengesRepository.findByUserIdAndChallengeId(userId, challengeId).isEmpty()) {
            DeclinedChallengesModel declined = new DeclinedChallengesModel();
            declined.setUserId(userId);
            declined.setChallengeId(challengeId);
            declinedChallengesRepository.save(declined);
        }
    }

    // ------------------------------------------------------------ settings, savings, sources

    // No row yet means the user has never switched challenges on
    @Transactional(readOnly = true)
    public GamificationSettingsDTO getGamificationSettings(UUID userId) {
        return new GamificationSettingsDTO(gamificationSettingsRepository.findByUserId(userId)
                .map(UserGamificationSettingsModel::isChallengesEnabled)
                .orElse(false));
    }

    @Transactional
    public GamificationSettingsDTO updateGamificationSettings(UUID userId, Boolean challengesEnabled) {
        UserGamificationSettingsModel settings = gamificationSettingsRepository.findByUserId(userId)
                .orElseGet(() -> UserGamificationSettingsModel.builder().userId(userId).build());
        settings.setChallengesEnabled(Boolean.TRUE.equals(challengesEnabled));
        return new GamificationSettingsDTO(gamificationSettingsRepository.save(settings).isChallengesEnabled());
    }

    // What the savings goals currently hold, per currency, so the app never adds up money itself
    @Transactional(readOnly = true)
    public List<SavingsSummaryDTO> getSavingsSummary(UUID userId) {
        Map<String, List<SavingsGoalModel>> byCurrency = new TreeMap<>();
        savingsGoalRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .filter(g -> g.getSavedAmount().signum() > 0)
                .forEach(g -> byCurrency.computeIfAbsent(g.getCurrencyCode(), key -> new ArrayList<>()).add(g));

        return byCurrency.entrySet().stream()
                .map(e -> new SavingsSummaryDTO(
                        e.getKey(),
                        e.getValue().stream().map(SavingsGoalModel::getSavedAmount).reduce(BigDecimal.ZERO, BigDecimal::add),
                        (long) e.getValue().size(),
                        e.getValue().stream().map(SavingsGoalModel::getUpdatedAt).filter(Objects::nonNull)
                                .max(Comparator.naturalOrder()).orElse(null)))
                .toList();
    }

    // The ways money can come into an account
    public List<SourceDTO> getSources() {
        return Arrays.stream(Datatypes.PaymentMethod.values())
                .map(m -> new SourceDTO(
                        UUID.nameUUIDFromBytes(m.name().getBytes(StandardCharsets.UTF_8)),
                        switch (m) {
                            case BANK_TRANSFER -> "Bank transfer";
                            case MOBILE_MONEY -> "Mobile money";
                            case CARD -> "Card";
                            case USSD -> "USSD";
                            case QR_CODE -> "QrCode";
                            case WALLET -> "Wallet";
                        },
                        m))
                .toList();
    }

    // ------------------------------------------------------------ helpers

    private ChallengesModel requireChallenge(UUID challengeId) {
        return challengesRepository.findById(challengeId)
                .orElseThrow(() -> new ResourceNotFoundException("Challenge not found"));
    }

    // Same answer for "no such enrolment" and "someone else's enrolment"
    private UserChallengesModel requireOwnedEnrollment(UUID userId, UUID userChallengeId) {
        return userChallengesRepository.findById(userChallengeId)
                .filter(e -> e.getUserId().equals(userId))
                .orElseThrow(() -> new ResourceNotFoundException("Challenge enrollment not found"));
    }
}
