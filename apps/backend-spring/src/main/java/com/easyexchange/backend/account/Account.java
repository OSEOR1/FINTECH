package com.easyexchange.backend.account;

import java.math.BigDecimal;
import java.time.Instant;

import com.easyexchange.backend.user.User;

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
import jakarta.persistence.Version;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * A balance that money can sit in.
 *
 * <p>Before this entity existed the balance was a single column on
 * {@code users}, which made "a second account" and "a savings envelope"
 * both impossible and made every debit a read-modify-write race. Both
 * features and that bug are the same problem, so they get the same fix: the
 * balance moves onto a row that can be created more than once and can carry
 * a {@link Version}.
 *
 * <p>{@code version} is what makes concurrent debits safe. Two transfers
 * firing at once now collide on the optimistic lock and the loser retries,
 * instead of both reading the old balance and both succeeding.
 */
@Entity
@Table(name = "accounts")
@Getter
@Setter
@NoArgsConstructor
public class Account {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 8)
    private AccountKind kind = AccountKind.MAIN;

    /** What the user calls it — "Compte principal", "Loyer", "Boutique". */
    @Column(nullable = false)
    private String label;

    /**
     * Null for a JAR, which by definition cannot be paid into from outside.
     * The MAIN account inherits the number the user already had, so account
     * numbers printed on old receipts keep resolving.
     */
    @Column(name = "account_number", unique = true)
    private String accountNumber;

    @Column(nullable = false, precision = 14, scale = 2)
    private BigDecimal balance = BigDecimal.ZERO;

    /** Jars only: what the user is saving towards. Drives the progress bar. */
    @Column(name = "target_amount", precision = 14, scale = 2)
    private BigDecimal targetAmount;

    @Column(name = "color_key", nullable = false)
    private String colorKey = "brand";

    @Column(name = "icon_key", nullable = false)
    private String iconKey = "wallet";

    /** Closed accounts stay for their transaction history; they just can't be used. */
    @Column(nullable = false)
    private boolean archived = false;

    @Version
    @Column(nullable = false)
    private Long version;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @PrePersist
    void onCreate() {
        if (createdAt == null) {
            createdAt = Instant.now();
        }
    }

    public boolean isMain() {
        return kind == AccountKind.MAIN;
    }

    public boolean isJar() {
        return kind == AccountKind.JAR;
    }
}
