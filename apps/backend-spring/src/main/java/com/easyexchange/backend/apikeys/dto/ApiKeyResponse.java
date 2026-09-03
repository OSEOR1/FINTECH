package com.easyexchange.backend.apikeys.dto;

import com.easyexchange.backend.apikeys.ApiKey;

public record ApiKeyResponse(Long id, String label, String masked, boolean active, java.time.Instant createdAt) {
    public static ApiKeyResponse from(ApiKey key) {
        return new ApiKeyResponse(key.getId(), key.getLabel(), key.getMasked(), key.isActive(), key.getCreatedAt());
    }
}
