package com.easyexchange.backend.wallet;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;

import com.easyexchange.backend.user.User;

public interface TransactionRepository extends JpaRepository<Transaction, Long> {
    List<Transaction> findByOwnerOrderByCreatedAtDesc(User owner);

    void deleteByOwner(User owner);
}
