package com.easyexchange.backend.wallet;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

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
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "invoices")
@Getter
@Setter
@NoArgsConstructor
public class Invoice {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    /** Which pocket this bill belongs to. Backfilled to MAIN for old rows. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "account_id")
    private Account account;

    @Column(nullable = false)
    private String provider;

    @Column(nullable = false)
    private String category;

    @Column(nullable = false)
    private String label;

    @Column(nullable = false, precision = 14, scale = 2)
    private BigDecimal amount;

    /**
     * A real date, not a display string.
     *
     * <p>This used to be a {@code String} that nothing ever parsed, which
     * meant no overdue detection, no reminders and a sort order that only
     * worked by luck because one client happened to send ISO dates. The old
     * {@code due_date} varchar column is left in the table (relaxed to
     * nullable by the migration) rather than dropped, since {@code
     * ddl-auto=update} cannot rewrite a column type in place.
     *
     * <p>Deliberately not {@code nullable = false}: Hibernate's schema
     * updater cannot add a NOT NULL column to a table that already has rows.
     * The migration backfills it and {@link WalletService} rejects a blank
     * one, so it is effectively required — same reasoning as {@code
     * users.account_type}.
     */
    @Column(name = "due_on")
    private LocalDate dueOn;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 8)
    private Status status = Status.DUE;

    /**
     * Which way the money goes. PAYABLE is a bill the user owes — the only
     * kind that existed before. RECEIVABLE is one the user has issued to
     * someone else and is waiting to be paid for.
     */
    @Enumerated(EnumType.STRING)
    @Column(length = 12)
    private Direction direction = Direction.PAYABLE;

    /** How often this bill comes back. NONE is a one-off. */
    @Enumerated(EnumType.STRING)
    @Column(length = 12)
    private Recurrence recurrence = Recurrence.NONE;

    /**
     * Set when this row was generated automatically from a recurring one, so
     * regeneration can be made idempotent and the chain is traceable.
     */
    @Column(name = "recurred_from_id")
    private Long recurredFromId;

    @Column(name = "paid_at")
    private Instant paidAt;

    /** How it was settled — "Solde easyExchange", "Carte bancaire", an operator… */
    @Column(name = "paid_method")
    private String paidMethod;

    /** The ledger row that settled it, so a paid invoice links to its receipt. */
    @Column(name = "paid_ref")
    private String paidRef;

    /**
     * True when the invoice was settled outside easyExchange — the user told
     * us they paid it by card or at the counter, and no money moved through
     * the wallet. Kept explicit so the ledger can stay honest about it.
     */
    @Column(name = "settled_externally", nullable = false)
    private boolean settledExternally = false;

    @Column(nullable = false, unique = true)
    private String ref;

    @Column(name = "color_key", nullable = false)
    private String colorKey = "brand";

    /** Overdue is derived, never stored — storing it would need a nightly job to stay true. */
    public boolean isOverdue() {
        return status == Status.DUE && dueOn != null && dueOn.isBefore(LocalDate.now());
    }

    public enum Status {
        DUE("due"),
        PAID("paid");

        private final String code;

        Status(String code) {
            this.code = code;
        }

        @JsonValue
        public String getCode() {
            return code;
        }
    }

    public enum Direction {
        PAYABLE("payable"),
        RECEIVABLE("receivable");

        private final String code;

        Direction(String code) {
            this.code = code;
        }

        @JsonValue
        public String getCode() {
            return code;
        }

        public static Direction fromWire(String wire) {
            return wire != null && wire.trim().equalsIgnoreCase("receivable") ? RECEIVABLE : PAYABLE;
        }
    }

    public enum Recurrence {
        NONE("none"),
        WEEKLY("weekly"),
        MONTHLY("monthly"),
        QUARTERLY("quarterly"),
        YEARLY("yearly");

        private final String code;

        Recurrence(String code) {
            this.code = code;
        }

        @JsonValue
        public String getCode() {
            return code;
        }

        public static Recurrence fromWire(String wire) {
            if (wire == null || wire.isBlank()) {
                return NONE;
            }
            return switch (wire.trim().toLowerCase()) {
                case "weekly" -> WEEKLY;
                case "monthly" -> MONTHLY;
                case "quarterly" -> QUARTERLY;
                case "yearly" -> YEARLY;
                default -> NONE;
            };
        }

        /** When the next occurrence of a bill due on {@code from} falls. */
        public LocalDate next(LocalDate from) {
            return switch (this) {
                case NONE -> null;
                case WEEKLY -> from.plusWeeks(1);
                case MONTHLY -> from.plusMonths(1);
                case QUARTERLY -> from.plusMonths(3);
                case YEARLY -> from.plusYears(1);
            };
        }
    }
}
