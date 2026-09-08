package com.easyexchange.backend.wallet.dto;

import jakarta.validation.constraints.NotBlank;

/**
 * @param label      optional — left blank, it's derived from provider +
 *                   category ("Facture &lt;provider&gt; — &lt;category&gt;").
 * @param dueDate    ISO {@code AAAA-MM-JJ}. Parsed into a real date now,
 *                   which is what makes overdue detection and reminders
 *                   possible.
 * @param direction  "payable" (default) or "receivable".
 * @param recurrence "none" (default), "weekly", "monthly", "quarterly", "yearly".
 */
public record InvoiceCreateRequest(
        @NotBlank(message = "Le fournisseur est requis.") String provider,
        @NotBlank(message = "La catégorie est requise.") String category,
        String label,
        @NotBlank(message = "Le montant est requis.") String amount,
        @NotBlank(message = "L'échéance est requise.") String dueDate,
        String direction,
        String recurrence) {
}
