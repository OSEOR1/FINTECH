package com.easyexchange.backend.wallet.dto;

import jakarta.validation.constraints.NotBlank;

/** {@code label} is optional — left blank, it's derived from provider +
 * category ("Facture <provider> — <category>"). */
public record InvoiceCreateRequest(
        @NotBlank(message = "Le fournisseur est requis.") String provider,
        @NotBlank(message = "La catégorie est requise.") String category,
        String label,
        @NotBlank(message = "Le montant est requis.") String amount,
        @NotBlank(message = "L'échéance est requise.") String dueDate) {
}
