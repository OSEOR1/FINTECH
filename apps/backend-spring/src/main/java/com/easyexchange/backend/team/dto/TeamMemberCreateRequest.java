package com.easyexchange.backend.team.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record TeamMemberCreateRequest(
        @NotBlank(message = "Le nom est requis.") String name,
        @NotBlank(message = "Un email est requis.") @Email(message = "Email invalide.") String email,
        @NotBlank(message = "Le rôle est requis.") String role) {
}
