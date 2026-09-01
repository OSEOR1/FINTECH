package com.easyexchange.backend.wallet.dto;

import jakarta.validation.constraints.NotBlank;

public record ContactCreateRequest(
        @NotBlank(message = "Le nom est requis.") String name,
        @NotBlank(message = "Le téléphone est requis.") String phone,
        String accountRef) {
}
