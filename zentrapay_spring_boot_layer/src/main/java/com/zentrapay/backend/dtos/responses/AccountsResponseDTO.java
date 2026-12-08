package com.zentrapay.backend.dto.response.bank;

import com.zentrapay.backend.entity.BanksModel;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class AccountsResponseDTO {
    private List<AccountsDTO> accounts;
}