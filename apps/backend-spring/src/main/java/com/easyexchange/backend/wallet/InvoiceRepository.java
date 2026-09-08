package com.easyexchange.backend.wallet;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.user.User;

public interface InvoiceRepository extends JpaRepository<Invoice, Long> {

    /**
     * Outstanding bills first, then by deadline.
     *
     * <p>Written as HQL rather than a derived name because the ordering
     * needs explicit null handling, and because sorting on the typed
     * {@code dueOn} is the point: the old ordering was lexicographic over a
     * free-text column and only looked chronological because one client
     * happened to send ISO strings.
     */
    @Query("""
            SELECT i FROM Invoice i
            WHERE i.owner = :owner
            ORDER BY i.status ASC, i.dueOn ASC NULLS LAST, i.id ASC
            """)
    List<Invoice> findForOwner(@Param("owner") User owner);

    @Query("""
            SELECT i FROM Invoice i
            WHERE i.account = :account
            ORDER BY i.status ASC, i.dueOn ASC NULLS LAST, i.id ASC
            """)
    List<Invoice> findForAccount(@Param("account") Account account);

    Optional<Invoice> findByIdAndOwner(Long id, User owner);

    void deleteByOwner(User owner);
}
