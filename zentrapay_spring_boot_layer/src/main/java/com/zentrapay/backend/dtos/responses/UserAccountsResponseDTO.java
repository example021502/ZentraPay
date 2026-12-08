package com.zentrapay.backend.dto.response.bank;

import com.zentrapay.backend.dto.request.bank.UserAccountsDTO;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class UserAccountsResponseDTO {
    private UserAccountsDTO primary;
    private List<UserAccountsDTO> accounts;
}