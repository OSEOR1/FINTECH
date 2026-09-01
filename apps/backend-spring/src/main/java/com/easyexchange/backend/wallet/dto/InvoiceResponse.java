package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.wallet.Invoice;

public record InvoiceResponse(
        Long id,
        String provider,
        String category,
        String label,
        String amount,
        String dueDate,
        Invoice.Status status,
        String ref,
        String colorKey) {

    public static InvoiceResponse from(Invoice invoice) {
        return new InvoiceResponse(
                invoice.getId(), invoice.getProvider(), invoice.getCategory(), invoice.getLabel(),
                Money.format(invoice.getAmount()), invoice.getDueDate(), invoice.getStatus(), invoice.getRef(),
                invoice.getColorKey());
    }
}
