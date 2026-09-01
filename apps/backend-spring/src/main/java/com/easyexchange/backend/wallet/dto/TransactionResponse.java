package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.wallet.Transaction;

public record TransactionResponse(
        Long id,
        Transaction.Kind kind,
        String label,
        String meta,
        String amount,
        Transaction.Status status,
        String ref,
        java.time.Instant createdAt) {

    public static TransactionResponse from(Transaction tx) {
        return new TransactionResponse(
                tx.getId(), tx.getKind(), tx.getLabel(), tx.getMeta(), Money.format(tx.getAmount()),
                tx.getStatus(), tx.getRef(), tx.getCreatedAt());
    }
}
