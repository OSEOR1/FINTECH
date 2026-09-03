package com.easyexchange.backend.apikeys.dto;

import com.easyexchange.backend.apikeys.ApiKey;

/** Returned only from the create endpoint — carries the full plaintext key,
 * shown to the user exactly once. Every later read uses {@link ApiKeyResponse}. */
public record ApiKeyCreateResponse(Long id, String label, String value, java.time.Instant createdAt) {
    public static ApiKeyCreateResponse from(ApiKey key) {
        return new ApiKeyCreateResponse(key.getId(), key.getLabel(), key.getValue(), key.getCreatedAt());
    }
}
