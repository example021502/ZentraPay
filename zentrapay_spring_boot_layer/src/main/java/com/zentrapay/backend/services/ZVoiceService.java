package com.zentrapay.backend.services;

import com.zentrapay.backend.dto.voice.VoiceDTOs.VoiceCommandRequestDTO;
import com.zentrapay.backend.dto.voice.VoiceDTOs.VoiceCommandResponseDTO;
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
public class ZVoiceService {

    private final UserRepository userRepository;

    @Transactional(readOnly = true)
    public List<VoiceCommandResponseDTO> getHistory(UUID userId) {
        // Implementation would fetch voice history
        return List.of();
    }

    @Transactional
    public VoiceCommandResponseDTO record(UUID userId, VoiceCommandRequestDTO request) {
        // Implementation would record the voice command and get a reply
        return null;
    }
}