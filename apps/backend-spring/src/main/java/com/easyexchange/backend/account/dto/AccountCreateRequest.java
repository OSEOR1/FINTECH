package com.easyexchange.backend.account.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * @param kind         "sub" or "jar" — MAIN is never user-created.
 * @param targetAmount Jars only; optional savings goal.
 */
public record AccountCreateRequest(
        @NotBlank(message = "Le type de compte est requis.") String kind,
        @NotBlank(message = "Le nom est requis.") @Size(max = 40, message = "Le nom est trop long.") String label,
        String targetAmount,
        String colorKey,
        String iconKey) {
}
