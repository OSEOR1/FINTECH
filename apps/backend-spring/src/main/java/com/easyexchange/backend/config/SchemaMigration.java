package com.easyexchange.backend.config;

import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.InitializingBean;
import org.springframework.context.annotation.DependsOn;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * Moves the existing database onto the {@code accounts} model.
 *
 * <p>This project runs on {@code ddl-auto=update}, which will happily add a
 * table and add nullable columns but will not backfill data, will not
 * rewrite a column's type, and will fail outright trying to add a NOT NULL
 * column to a table that already has rows. Everything Hibernate cannot do
 * safely is done here instead, in plain idempotent SQL.
 *
 * <p>Runs as an {@link InitializingBean} rather than a {@code CommandLineRunner}
 * so it completes during context refresh — before the web server starts
 * accepting requests. {@code @DependsOn} the EntityManagerFactory guarantees
 * Hibernate has already created the new columns this code fills in.
 *
 * <p>Every statement is safe to run twice. When this project gains Flyway
 * these become {@code V2__accounts.sql} and this class goes away.
 */
@Component
@DependsOn("entityManagerFactory")
public class SchemaMigration implements InitializingBean {

    private static final Logger log = LoggerFactory.getLogger(SchemaMigration.class);

    private final JdbcTemplate jdbc;

    public SchemaMigration(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    /**
     * Deliberately not {@code @Transactional}. Several statements here are
     * expected to fail harmlessly on a database where they have already been
     * applied, and on Postgres a failed statement inside a transaction
     * aborts the whole thing — every statement after it would then fail with
     * "current transaction is aborted". Autocommit keeps each step
     * independent, which is safe because each one is idempotent on its own.
     */
    @Override
    public void afterPropertiesSet() {
        addColumnsHibernateCannot();
        widenEnumConstraints();
        relaxLegacyColumns();
        backfillMainAccounts();
        backfillTransactionAccounts();
        backfillInvoices();
        log.info("Schema migration: accounts model is up to date.");
    }

    /**
     * Adds the columns Hibernate's schema updater refuses to.
     *
     * <p>{@code ddl-auto=update} cannot add a NOT NULL column to a table
     * that already has rows: it emits the ALTER without a default and
     * Postgres rejects it, leaving the column missing and the entity
     * unmappable. Adding it here with a default is the same change Hibernate
     * wanted, done the one way that works on a populated table.
     */
    private void addColumnsHibernateCannot() {
        execIgnoring("ALTER TABLE invoices "
                + "ADD COLUMN IF NOT EXISTS settled_externally boolean NOT NULL DEFAULT false");
    }

    /**
     * Rewrites the CHECK constraints that pin an enum column to a fixed set
     * of values.
     *
     * <p>Hibernate writes one of these per {@code @Enumerated(STRING)}
     * column when it creates a table, and then never touches it again — so
     * adding a constant to an existing enum leaves the database rejecting
     * the new value with a constraint violation, which is what happened the
     * first time a jar move tried to write {@code MOVE}.
     *
     * <p>Dropped and recreated rather than dropped outright: the constraint
     * is worth keeping, it just has to know about the new members.
     */
    private void widenEnumConstraints() {
        replaceCheck("transactions", "transactions_kind_check", "kind",
                "RECHARGE", "TRANSFER_OUT", "TRANSFER_IN", "BILL", "WITHDRAWAL", "CREDIT", "FEE", "MOVE");
        replaceCheck("transactions", "transactions_status_check", "status",
                "VALIDATED", "PENDING", "SUSPECT", "PAID", "FAILED");
        replaceCheck("invoices", "invoices_status_check", "status", "DUE", "PAID");
    }

    private void replaceCheck(String table, String constraint, String column, String... allowed) {
        String values = String.join(", ", java.util.Arrays.stream(allowed)
                .map(v -> "'" + v + "'").toList());
        execIgnoring("ALTER TABLE %s DROP CONSTRAINT IF EXISTS %s".formatted(table, constraint));
        execIgnoring("ALTER TABLE %s ADD CONSTRAINT %s CHECK (%s IN (%s))"
                .formatted(table, constraint, column, values));
    }

    /**
     * Two columns are no longer written by the entities but still exist and
     * are still NOT NULL, which would break every future insert.
     *
     * <ul>
     * <li>{@code users.balance} — the balance now lives on the MAIN account.</li>
     * <li>{@code invoices.due_date} — replaced by the typed {@code due_on}.</li>
     * </ul>
     *
     * They are relaxed rather than dropped so a rollback still has its data.
     */
    private void relaxLegacyColumns() {
        execIgnoring("ALTER TABLE users ALTER COLUMN balance DROP NOT NULL");
        execIgnoring("ALTER TABLE users ALTER COLUMN balance SET DEFAULT 0");
        execIgnoring("ALTER TABLE invoices ALTER COLUMN due_date DROP NOT NULL");
    }

    /**
     * Gives every user a MAIN account carrying the balance and the account
     * number they already had, so nothing about their existing identity
     * changes — old receipts still resolve to the same number.
     */
    private void backfillMainAccounts() {
        int created = jdbc.update("""
                INSERT INTO accounts (
                    owner_id, kind, label, account_number, balance,
                    color_key, icon_key, archived, version, created_at)
                SELECT u.id, 'MAIN', 'Compte principal', u.account_number,
                       COALESCE(u.balance, 0), 'brand', 'wallet', false, 0,
                       COALESCE(u.date_joined, now())
                FROM users u
                WHERE NOT EXISTS (
                    SELECT 1 FROM accounts a WHERE a.owner_id = u.id AND a.kind = 'MAIN')
                """);
        if (created > 0) {
            log.info("Schema migration: opened {} main account(s) from existing users.", created);
            // The old column is now a stale copy of the truth. Zero it so
            // nothing can read it and believe it.
            jdbc.update("UPDATE users SET balance = 0 WHERE balance <> 0");
        }
    }

    /** Points historical ledger rows at the account they must have moved. */
    private void backfillTransactionAccounts() {
        int updated = jdbc.update("""
                UPDATE transactions t
                SET account_id = a.id
                FROM accounts a
                WHERE a.owner_id = t.owner_id AND a.kind = 'MAIN' AND t.account_id IS NULL
                """);
        if (updated > 0) {
            log.info("Schema migration: attached {} transaction(s) to a main account.", updated);
        }
    }

    /**
     * Attaches invoices to an account, converts the free-text due date into
     * a real one, and defaults the two new classifying columns.
     *
     * <p>The date conversion is deliberately forgiving: rows whose old
     * {@code due_date} was not ISO are left null rather than failing the
     * boot, and the API treats a null due date as "no deadline".
     */
    private void backfillInvoices() {
        jdbc.update("""
                UPDATE invoices i
                SET account_id = a.id
                FROM accounts a
                WHERE a.owner_id = i.owner_id AND a.kind = 'MAIN' AND i.account_id IS NULL
                """);

        int dated = jdbc.update("""
                UPDATE invoices
                SET due_on = due_date::date
                WHERE due_on IS NULL
                  AND due_date IS NOT NULL
                  AND due_date ~ '^\\d{4}-\\d{2}-\\d{2}$'
                """);
        if (dated > 0) {
            log.info("Schema migration: parsed {} invoice due date(s).", dated);
        }

        execIgnoring("UPDATE invoices SET direction = 'PAYABLE' WHERE direction IS NULL");
        execIgnoring("UPDATE invoices SET recurrence = 'NONE' WHERE recurrence IS NULL");
        execIgnoring("UPDATE invoices SET settled_externally = false WHERE settled_externally IS NULL");
        // Rows that predate the column arrive as PAID with no record of how.
        execIgnoring("""
                UPDATE invoices SET paid_method = 'Solde easyExchange'
                WHERE status = 'PAID' AND paid_method IS NULL
                """);
    }

    /**
     * Runs a statement that is expected to fail harmlessly on a database
     * where it has already been applied (or where the column never existed,
     * as on a database created fresh from the current entities).
     */
    private void execIgnoring(String sql) {
        try {
            jdbc.execute(sql);
        } catch (RuntimeException e) {
            log.debug("Schema migration: skipped [{}] — {}", firstLine(sql), e.getMessage());
        }
    }

    private static String firstLine(String sql) {
        List<String> lines = sql.strip().lines().toList();
        return lines.isEmpty() ? sql : lines.get(0);
    }
}
