package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.user.dto.UserResponse;

public record PayInvoiceResponse(
        String ref, InvoiceResponse invoice, UserResponse user, TransactionResponse transaction) {
}
