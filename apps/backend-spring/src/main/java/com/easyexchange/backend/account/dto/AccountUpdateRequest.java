package com.easyexchange.backend.account.dto;

import jakarta.validation.constraints.Size;

/** Every field optional — only what is sent gets changed. */
public record AccountUpdateRequest(
        @Size(max = 40, message = "Le nom est trop long.") String label,
        String targetAmount,
        String colorKey,
        String iconKey) {
}
