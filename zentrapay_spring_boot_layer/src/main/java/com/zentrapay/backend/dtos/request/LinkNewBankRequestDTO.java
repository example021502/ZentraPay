package com.zentrapay.backend.dto.request.bank;

import com.fasterxml.jackson.annotation.JsonAlias;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class LinkNewBankRequestDTO {
    private String institutionName;
    @JsonAlias({"institutionId", "bankCode"})
    private String institutionId;
    private String institutionCountry;
    private String afriLinkUserId;
    private String sessionId;
    private String publicToken;
    private Boolean hasAccountId;
    private String accountId;
    private Boolean hasToken;
}