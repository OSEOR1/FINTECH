package com.easyexchange.backend.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/**
 * @param password the account password — changing the thing that authorises
 *                 payments has to be authorised by something else.
 * @param pin      exactly four digits.
 */
public record SetPinRequest(
        @NotBlank(message = "Le mot de passe est requis.") String password,
        @NotBlank(message = "Le code PIN est requis.")
        @Pattern(regexp = "[0-9]{4}", message = "Le code PIN doit contenir 4 chiffres.") String pin) {
}
