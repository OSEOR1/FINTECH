package com.easyexchange.backend.user.dto;

import jakarta.validation.constraints.NotBlank;

/** Deleting an account re-asks for the password — a typed confirmation
 * phrase alone wouldn't prove it's really the account holder acting. */
public record DeleteAccountRequest(@NotBlank(message = "Mot de passe requis.") String password) {
}
