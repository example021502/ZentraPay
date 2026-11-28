package com.zentrapay.backend.service.card;

import com.zentrapay.backend.entity.UserCardModel;
import lombok.extern.slf4j.Slf4j;
import com.zentrapay.backend.entity.CardsModel;
import com.zentrapay.backend.repository.CardsRepository;
import com.zentrapay.backend.repository.UserCardsRepository;
import com.zentrapay.backend.dto.card.CardsDTO;
import com.zentrapay.backend.dto.card.UserCardsDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Collections;
import java.util.List;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class CardsServices {

    private final UserCardsRepository userCardsRepository;
    private final CardsRepository cardsRepository;

    /*
     * GETTING ALL THE OTHER CARDS
     * */
    @Transactional(readOnly = true)
    public List<CardsDTO> otherCards() {
        return cardsRepository.findAll().stream()
                .map(card -> new CardsDTO(
                        card.getId(),
                        card.getName(),
                        card.getBrand(),
                        card.getCardType(),
                        card.getDescription(),
                        card.getActive(),
                        card.getCreatedAt(),
                        card.getUpdatedAt()
                ))
                .toList();
    }

    /*
     * GETTING ALL THE LINKED CARDS
     * */
    @Transactional(readOnly = true)
    public List<UserCardsDTO> userCards(UUID userId) {
        // Lists the user's own cards together with the card details
        log.info("Loading cards for user {}", userId);
        List<UserCardModel> uCards = userCardsRepository.findByUserId(userId);
        if (uCards.isEmpty()) {
            return Collections.emptyList();
        }
        return uCards.stream().map(card -> {
            CardsModel cInfo = cardsRepository.findByCardId(card.getId());
            return new UserCardsDTO(
                    card.getId(),
                    card.getUserId(),
                    card.getAccountId(),
                    card.getCardId(),
                    card.getBalance(),
                    card.getName(),
                    card.getCurrencyCode(),
                    card.getProvider(),
                    card.getLast4(),
                    card.getBrand(),
                    card.getType(),
                    card.getExpMonth(),
                    card.getExpYear(),
                    card.getBilling_country(),
                    card.getIsDefault(),
                    card.getNfcEnabled(),
                    card.getQrEnabled(),
                    card.getStatus(),
                    card.getIssuedAt(),
                    card.getUpdatedAt(),
                    card.getLastUsedAt()
            );
        }).toList();
    }

    @Transactional
    public UserCardModel NewCard() {
        // CARD CREATION AND LINKING HERE ....
        return null;
    }

    @Transactional
    public boolean deleteCard() {
        // CARD DELETION HERE ....
        return true;
    }

    @Transactional
    public UserCardModel updateCard() {
        // CARD UPDATING HERE ....
        return null;
    }

}