package com.easyexchange.backend.wallet;

import java.math.BigDecimal;
import java.time.Instant;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.user.User;
import com.fasterxml.jackson.annotation.JsonValue;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "transactions")
@Getter
@Setter
@NoArgsConstructor
public class Transaction {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    /**
     * Which pocket this row moved. Nullable only so Hibernate's schema
     * update can add the column to a table that already has rows; the
     * backfill fills it in and every row written since carries it.
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "account_id")
    private Account account;

    /**
     * The other side, when there is one — the destination of a jar move, the
     * account credited by an internal transfer. Null for anything whose
     * counterparty is outside easyExchange.
     */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "counter_account_id")
    private Account counterAccount;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private Kind kind;

    @Column(nullable = false)
    private String label;

    /**
     * Free-text subtitle — a motif, "Payé via Carte bancaire", the operator
     * used. It must never hold a relative time: this column used to be
     * written as "À l'instant" at creation, which froze and left every
     * transaction in history claiming to be a few seconds old. The client
     * formats {@link #createdAt} instead.
     */
    @Column(nullable = false)
    private String meta = "";

    @Column(nullable = false, precision = 14, scale = 2)
    private BigDecimal amount;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private Status status = Status.VALIDATED;

    @Column(nullable = false, unique = true)
    private String ref;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @PrePersist
    void onCreate() {
        if (createdAt == null) {
            createdAt = Instant.now();
        }
    }

    public enum Kind {
        RECHARGE("recharge"),
        TRANSFER_OUT("transfer_out"),
        TRANSFER_IN("transfer_in"),
        BILL("bill"),
        WITHDRAWAL("withdrawal"),
        CREDIT("credit"),
        /** The fee charged on a transfer or a withdrawal, as its own row. */
        FEE("fee"),
        /**
         * Money changing pocket between two accounts of the same user.
         * Neither income nor spending — the wallet history hides these
         * unless the user asks for them.
         */
        MOVE("move");

        private final String code;

        Kind(String code) {
            this.code = code;
        }

        @JsonValue
        public String getCode() {
            return code;
        }
    }

    public enum Status {
        VALIDATED("valide"),
        PENDING("en_cours"),
        SUSPECT("suspect"),
        PAID("paye"),
        FAILED("echoue");

        private final String code;

        Status(String code) {
            this.code = code;
        }

        @JsonValue
        public String getCode() {
            return code;
        }
    }
}
