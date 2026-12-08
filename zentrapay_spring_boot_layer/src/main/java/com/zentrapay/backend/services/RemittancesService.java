package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.remit.*;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
@Transactional
public class RemittancesService {

    private final UserRepository userRepository;

    @Transactional(readOnly = true)
    public RemitQuoteResponseDTO quote(RemitQuoteRequestDTO request) {
        return new RemitQuoteResponseDTO();
    }

    @Transactional
    public RemitResponseDTO send(UUID userId, RemitRequestDTO request) {
        return new RemitResponseDTO();
    }

    @Transactional(readOnly = true)
    public List<RemitResponseDTO> history(UUID userId) {
        return List.of();
    }

    @Transactional(readOnly = true)
    public RemitQuoteResponseDTO rates(String source, String destination, BigDecimal amount) {
        return new RemitQuoteResponseDTO();
    }
}