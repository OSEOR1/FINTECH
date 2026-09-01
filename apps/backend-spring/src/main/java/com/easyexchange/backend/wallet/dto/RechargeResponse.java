package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.user.dto.UserResponse;

public record RechargeResponse(String ref, UserResponse user, TransactionResponse transaction) {
}
