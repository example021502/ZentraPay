package com.zentrapay.backend.dto.transaction;

import com.zentrapay.backend.dto.transaction.response.TransactionResponse;

import java.util.List;

/**
 * Matches the frontend's {@code TransactionPage.fromJson} shape exactly:
 * {content, page, size, totalElements, totalPages}.
 */
public record TransactionPageDTO(
        List<TransactionResponse> content,
        int page,
        int size,
        long totalElements,
        int totalPages
) {
}
