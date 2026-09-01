package com.easyexchange.backend.user.dto;

import jakarta.validation.constraints.NotBlank;

public record LoginRequest(
        @NotBlank(message = "Un email est requis.") String email,
        @NotBlank(message = "Un mot de passe est requis.") String password) {
}
