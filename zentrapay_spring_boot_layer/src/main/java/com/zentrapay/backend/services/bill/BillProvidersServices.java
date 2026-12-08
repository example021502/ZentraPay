package com.zentrapay.backend.services.bill;

import com.zentrapay.backend.dto.bill.LinkedBillProviderDTO;
import com.zentrapay.backend.entity.BillProviderModel;
import com.zentrapay.backend.entity.UserBillProviderModel;
import com.zentrapay.backend.repository.BillProviderRepository;
import com.zentrapay.backend.repository.UserBillProvidersRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

// The biller accounts (meter, smartcard, phone number ...) a user has saved
@Service
@RequiredArgsConstructor
public class BillProvidersServices {

    private final UserBillProvidersRepository userBillProvidersRepository;
    private final BillProviderRepository billProviderRepository;

    @Transactional(readOnly = true)
    public List<LinkedBillProviderDTO> getAccounts(UUID userId) {
        List<UserBillProviderModel> links = userBillProvidersRepository.findByUserId(userId);
        Map<UUID, BillProviderModel> providers = billProviderRepository
                .findAllById(links.stream().map(UserBillProviderModel::getProviderId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(BillProviderModel::getId, Function.identity()));
        return links.stream().map(link -> {
            BillProviderModel provider = providers.get(link.getProviderId());
            return new LinkedBillProviderDTO(link.getId(), link.getProviderId(),
                    provider == null ? null : provider.getName(), link.getAccountReference(), link.getCurrencyCode(),
                    link.getLabel(), link.getCustomerName(), link.isActive(), link.getLinkedAt());
        }).toList();
    }

    // Remembers the biller account after a payment, so the user can pick it next time
    @Transactional
    public void remember(UUID userId, BillProviderModel provider, String customerReference, String currencyCode,
                         String customerName) {
        UserBillProviderModel link = userBillProvidersRepository.findByUserId(userId).stream()
                .filter(l -> l.getProviderId().equals(provider.getId())
                        && l.getAccountReference().equalsIgnoreCase(customerReference))
                .findFirst()
                .orElseGet(() -> {
                    UserBillProviderModel created = new UserBillProviderModel();
                    created.setUserId(userId);
                    created.setProviderId(provider.getId());
                    created.setAccountReference(customerReference);
                    created.setLabel(provider.getName().length() > 100
                            ? provider.getName().substring(0, 100) : provider.getName());
                    return created;
                });
        link.setCurrencyCode(currencyCode);
        if (customerName != null && !customerName.isBlank()) {
            link.setCustomerName(customerName.trim());
        }
        link.setActive(true);
        userBillProvidersRepository.save(link);
    }
}
