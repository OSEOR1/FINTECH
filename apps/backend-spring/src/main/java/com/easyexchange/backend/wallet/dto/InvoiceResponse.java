package com.easyexchange.backend.wallet.dto;

import java.time.Instant;
import java.time.LocalDate;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.wallet.Invoice;

public record InvoiceResponse(
        Long id,
        Long accountId,
        String provider,
        String category,
        String label,
        String amount,
        LocalDate dueOn,
        /** Kept as the ISO string too, so a client reading the old
         * {@code due_date} key doesn't break on this release. */
        String dueDate,
        Invoice.Status status,
        Invoice.Direction direction,
        Invoice.Recurrence recurrence,
        boolean overdue,
        boolean settledExternally,
        Instant paidAt,
        String paidMethod,
        String paidRef,
        String ref,
        String colorKey) {

    public static InvoiceResponse from(Invoice invoice) {
        LocalDate due = invoice.getDueOn();
        return new InvoiceResponse(
                invoice.getId(),
                invoice.getAccount() == null ? null : invoice.getAccount().getId(),
                invoice.getProvider(),
                invoice.getCategory(),
                invoice.getLabel(),
                Money.format(invoice.getAmount()),
                due,
                due == null ? null : due.toString(),
                invoice.getStatus(),
                invoice.getDirection(),
                invoice.getRecurrence(),
                invoice.isOverdue(),
                invoice.isSettledExternally(),
                invoice.getPaidAt(),
                invoice.getPaidMethod(),
                invoice.getPaidRef(),
                invoice.getRef(),
                invoice.getColorKey());
    }
}
