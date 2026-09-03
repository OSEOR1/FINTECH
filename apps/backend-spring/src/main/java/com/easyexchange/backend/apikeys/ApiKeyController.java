package com.easyexchange.backend.apikeys;

import java.security.SecureRandom;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.easyexchange.backend.apikeys.dto.ApiKeyCreateRequest;
import com.easyexchange.backend.apikeys.dto.ApiKeyCreateResponse;
import com.easyexchange.backend.apikeys.dto.ApiKeyResponse;
import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.user.User;

import jakarta.validation.Valid;

@RestController
@RequestMapping("/api/api-keys")
public class ApiKeyController {

    private static final String ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final ApiKeyRepository apiKeyRepository;

    public ApiKeyController(ApiKeyRepository apiKeyRepository) {
        this.apiKeyRepository = apiKeyRepository;
    }

    @GetMapping("/")
    public List<ApiKeyResponse> list(@AuthenticationPrincipal User user) {
        return apiKeyRepository.findByOwnerOrderByCreatedAtDesc(user).stream().map(ApiKeyResponse::from).toList();
    }

    @PostMapping("/")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiKeyCreateResponse create(@AuthenticationPrincipal User user, @Valid @RequestBody ApiKeyCreateRequest request) {
        ApiKey key = new ApiKey(user, request.label(), generateKeyValue());
        return ApiKeyCreateResponse.from(apiKeyRepository.save(key));
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void revoke(@AuthenticationPrincipal User user, @PathVariable Long id) {
        ApiKey key = apiKeyRepository.findByIdAndOwner(id, user)
                .orElseThrow(() -> ApiException.notFound("Clé introuvable."));
        apiKeyRepository.delete(key);
    }

    private String generateKeyValue() {
        StringBuilder sb = new StringBuilder(32);
        for (int i = 0; i < 32; i++) {
            sb.append(ALPHABET.charAt(RANDOM.nextInt(ALPHABET.length())));
        }
        return sb.toString();
    }
}
