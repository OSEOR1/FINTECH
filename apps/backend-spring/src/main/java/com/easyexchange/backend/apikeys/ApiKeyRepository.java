package com.easyexchange.backend.apikeys;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import com.easyexchange.backend.user.User;

public interface ApiKeyRepository extends JpaRepository<ApiKey, Long> {
    List<ApiKey> findByOwnerOrderByCreatedAtDesc(User owner);

    Optional<ApiKey> findByIdAndOwner(Long id, User owner);

    void deleteByOwner(User owner);
}
