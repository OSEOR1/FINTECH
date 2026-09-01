package com.easyexchange.backend.user.dto;

import jakarta.validation.constraints.NotBlank;

public record TokenRefreshRequest(@NotBlank(message = "Le token de rafraîchissement est requis.") String refresh) {
}
