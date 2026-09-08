package com.easyexchange.backend.account;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

import com.easyexchange.backend.user.User;

public interface AccountRepository extends JpaRepository<Account, Long> {

    List<Account> findByOwnerAndArchivedFalseOrderByKindAscIdAsc(User owner);

    List<Account> findByOwner(User owner);

    Optional<Account> findByIdAndOwner(Long id, User owner);

    Optional<Account> findByOwnerAndKind(User owner, AccountKind kind);

    /** Resolves a transfer destination: only addressable accounts count. */
    Optional<Account> findByAccountNumber(String accountNumber);

    long countByOwnerAndKindAndArchivedFalse(User owner, AccountKind kind);

    boolean existsByAccountNumber(String accountNumber);

    void deleteByOwner(User owner);
}
