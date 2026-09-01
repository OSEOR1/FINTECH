package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.user.dto.UserResponse;

public record TransferResponse(
        String ref, String total, ContactResponse contact, UserResponse user, TransactionResponse transaction) {
}
