package com.easyexchange.backend.wallet.dto;

/** Every field optional — only what is sent gets changed. */
public record InvoiceUpdateRequest(
        String provider,
        String category,
        String label,
        String amount,
        String dueDate,
        String recurrence) {

    /** Reuses the create shape so {@code WalletService} has one code path. */
    public InvoiceCreateRequest asCreateShape() {
        return new InvoiceCreateRequest(provider, category, label, amount, dueDate, null, recurrence);
    }
}
