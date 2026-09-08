package com.easyexchange.backend.account.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

/**
 * Moves money between two accounts of the same user.
 *
 * <p>This is not a transfer and must never be billed or counted as spending
 * — it is the same person's money changing pocket.
 */
public record MoveRequest(
        @NotNull(message = "Le compte source est requis.") Long fromAccountId,
        @NotNull(message = "Le compte de destination est requis.") Long toAccountId,
        @NotBlank(message = "Montant invalide.") String amount) {
}
