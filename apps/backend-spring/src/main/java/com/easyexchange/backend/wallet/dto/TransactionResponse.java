package com.easyexchange.backend.wallet.dto;

import java.time.Instant;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.wallet.Transaction;

public record TransactionResponse(
        Long id,
        Long accountId,
        Long counterAccountId,
        Transaction.Kind kind,
        String label,
        String meta,
        String amount,
        Transaction.Status status,
        String ref,
        Instant createdAt) {

    public static TransactionResponse from(Transaction tx) {
        return new TransactionResponse(
                tx.getId(),
                tx.getAccount() == null ? null : tx.getAccount().getId(),
                tx.getCounterAccount() == null ? null : tx.getCounterAccount().getId(),
                tx.getKind(),
                tx.getLabel(),
                tx.getMeta(),
                Money.format(tx.getAmount()),
                tx.getStatus(),
                tx.getRef(),
                tx.getCreatedAt());
    }
}
