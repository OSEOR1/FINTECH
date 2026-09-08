package com.easyexchange.backend.wallet;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.user.User;

public interface TransactionRepository extends JpaRepository<Transaction, Long> {

    List<Transaction> findByOwnerOrderByCreatedAtDesc(User owner);

    List<Transaction> findByAccountOrderByCreatedAtDesc(Account account);

    /**
     * Everything that left the user today, fees included, as a positive
     * number. Internal moves between the user's own accounts are excluded —
     * shuffling your own money between pockets is not spending, and counting
     * it against a daily cap would let a jar top-up lock you out of paying
     * a bill.
     */
    @Query("""
            SELECT COALESCE(SUM(-t.amount), 0) FROM Transaction t
            WHERE t.owner = :owner
              AND t.createdAt >= :since
              AND t.amount < 0
              AND t.kind <> com.easyexchange.backend.wallet.Transaction$Kind.MOVE
              AND t.status <> com.easyexchange.backend.wallet.Transaction$Status.FAILED
            """)
    BigDecimal sumOutboundSince(@Param("owner") User owner, @Param("since") Instant since);

    /** Everything credited to the user today, on the same exclusions. */
    @Query("""
            SELECT COALESCE(SUM(t.amount), 0) FROM Transaction t
            WHERE t.owner = :owner
              AND t.createdAt >= :since
              AND t.amount > 0
              AND t.kind <> com.easyexchange.backend.wallet.Transaction$Kind.MOVE
              AND t.status <> com.easyexchange.backend.wallet.Transaction$Status.FAILED
            """)
    BigDecimal sumInboundSince(@Param("owner") User owner, @Param("since") Instant since);

    void deleteByOwner(User owner);
}
