package com.easyexchange.backend.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RegisterRequest(
        @NotBlank(message = "Le nom est requis.") String name,
        @NotBlank(message = "Un email est requis.") @Email(message = "Email invalide.") String email,
        @NotBlank(message = "Le téléphone est requis.") String phone,
        @NotBlank(message = "Un mot de passe est requis.") @Size(min = 8, message = "Le mot de passe doit contenir au moins 8 caractères.") String password,
        /** "personal" or "business" — defaults to "personal" when absent. */
        String accountType,
        /** Required when accountType is "business". */
        String companyName) {
}
