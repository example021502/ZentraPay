package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.PaymentChannel;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PaymentChannelRepository extends JpaRepository<PaymentChannel, UUID> {

    List<PaymentChannel> findByCountryCodeIgnoreCaseAndChannelTypeIgnoreCase(String countryCode, String channelType);

    List<PaymentChannel> findByCountryCodeIgnoreCase(String countryCode);

    Optional<PaymentChannel> findFirstByChannelCodeIgnoreCaseAndCountryCodeIgnoreCase(String channelCode, String countryCode);
}
