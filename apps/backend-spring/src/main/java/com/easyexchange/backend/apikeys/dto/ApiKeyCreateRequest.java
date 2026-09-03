package com.easyexchange.backend.apikeys.dto;

import jakarta.validation.constraints.NotBlank;

public record ApiKeyCreateRequest(@NotBlank(message = "Un nom est requis.") String label) {
}
