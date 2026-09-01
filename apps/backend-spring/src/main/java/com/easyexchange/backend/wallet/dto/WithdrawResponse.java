package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.user.dto.UserResponse;

public record WithdrawResponse(String ref, String total, UserResponse user, TransactionResponse transaction) {
}
