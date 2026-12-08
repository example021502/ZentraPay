package com.zentrapay.backend.services;

import com.zentrapay.backend.entity.UserCardModel;
import com.zentrapay.backend.repository.UserCardsRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
@Transactional
public class CardVaultService {

    private final UserCardsRepository userCardsRepository;

    @Transactional(readOnly = true)
    public List<UserCardModel> getUserCards(UUID userId) {
        return userCardsRepository.findByUserId(userId);
    }

    @Transactional
    public UserCardModel addCard(UserCardModel card) {
        return userCardsRepository.save(card);
    }

    @Transactional
    public void removeCard(UUID cardId, UUID userId) {
        userCardsRepository.deleteByIdAndUserId(cardId, userId);
    }
}