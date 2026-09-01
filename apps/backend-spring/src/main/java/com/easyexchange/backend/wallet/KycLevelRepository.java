package com.easyexchange.backend.wallet;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

public interface KycLevelRepository extends JpaRepository<KycLevel, Long> {
    List<KycLevel> findAllByOrderByLevelAsc();

    Optional<KycLevel> findByLevel(Integer level);
}
