package com.zentrapay.backend.dto.response.bank;

import com.zentrapay.backend.entity.UserBudgetModel;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@AllArgsConstructor
@NoArgsConstructor
public class BankingInsightDTOs {
    private BudgetDTO budget;
    private InsightsDTO insights;
    private SpendCategoryDTO spendCategory;
}

@Data
@AllArgsConstructor
@NoArgsConstructor
public class BudgetDTO {
    private String currencyCode;
    private BigDecimal limit;
    private BigDecimal spent;
    private BigDecimal remaining;
    private Datatypes.BudgetPeriod period;
}

@Data
@AllArgsConstructor
@NoArgsConstructor
public class InsightsDTO {
    private BigDecimal spend;
    private BigDecimal income;
    private Datatypes.BudgetPeriod period;
    private java.util.List<SpendCategoryDTO> topCategories;
}

@Data
@AllArgsConstructor
@NoArgsConstructor
public class SpendCategoryDTO {
    private String category;
    private BigDecimal amount;
}