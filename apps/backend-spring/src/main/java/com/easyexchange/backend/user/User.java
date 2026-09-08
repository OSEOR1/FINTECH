package com.easyexchange.backend.user;

import java.time.Instant;
import java.util.Collection;
import java.util.List;

import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "users")
@Getter
@Setter
@NoArgsConstructor
public class User implements UserDetails {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private String email;

    @Column(nullable = false)
    private String password;

    @Column(nullable = false)
    private String name;

    @Column(nullable = false, unique = true)
    private String phone;

    @Column(name = "account_number", nullable = false, unique = true)
    private String accountNumber;

    @Column(name = "level_label", nullable = false)
    private String levelLabel = "Niveau basique";

    @Column(name = "kyc_level", nullable = false)
    private Integer kycLevel = 1;

    // The balance deliberately does not live here any more: it moved onto
    // Account, so a user can hold several of them and so a debit can take an
    // optimistic lock. The `users.balance` column still exists in the
    // database — SchemaMigration relaxes it to nullable and zeroes it — but
    // nothing reads it. Use AccountService.totalBalance(user).

    @Column(nullable = false)
    private boolean verified = false;

    @Column(name = "pin_enabled", nullable = false)
    private boolean pinEnabled = true;

    /**
     * BCrypt hash of the 4-digit transaction PIN, or null when the user has
     * not chosen one yet.
     *
     * <p>Before this existed the PIN was the literal string "1234" compiled
     * into the mobile app and checked on the device — so every account had
     * the same PIN, and any client that skipped the sheet moved money
     * without one. Hashed and verified server-side, it is a real second
     * factor on a debit.
     */
    @Column(name = "pin_hash")
    private String pinHash;

    @Column(name = "pin_updated_at")
    private Instant pinUpdatedAt;

    @Column(name = "two_fa_enabled", nullable = false)
    private boolean twoFaEnabled = true;

    @Column(name = "notifications_enabled", nullable = false)
    private boolean notificationsEnabled = true;

    @Column(nullable = false)
    private String language = "Français";

    // No columnDefinition here on purpose: Hibernate's schema-update migrator
    // folds a columnDefinition's "default" clause into `ALTER COLUMN ... SET
    // DATA TYPE ... DEFAULT ...`, which Postgres rejects (DEFAULT isn't valid
    // there) — it would fail that ALTER on every single startup. The column
    // already exists with data from the original migration; a NOT NULL
    // column with no default is only a hazard when adding it to a table
    // that already has rows, which doesn't apply going forward.
    @Enumerated(EnumType.STRING)
    @Column(name = "account_type", nullable = false, length = 20)
    private AccountType accountType = AccountType.PERSONAL;

    @Column(name = "company_name")
    private String companyName;

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Column(name = "is_staff", nullable = false)
    private boolean staff = false;

    @Column(name = "date_joined", nullable = false)
    private Instant dateJoined;

    @PrePersist
    void onCreate() {
        if (dateJoined == null) {
            dateJoined = Instant.now();
        }
    }

    public String getInitials() {
        if (name == null || name.isBlank()) {
            return "?";
        }
        String[] parts = name.trim().split("\\s+");
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < Math.min(2, parts.length); i++) {
            if (!parts[i].isEmpty()) {
                sb.append(Character.toUpperCase(parts[i].charAt(0)));
            }
        }
        return sb.isEmpty() ? "?" : sb.toString();
    }

    @Override
    public Collection<? extends GrantedAuthority> getAuthorities() {
        return staff ? List.of(new SimpleGrantedAuthority("ROLE_ADMIN"), new SimpleGrantedAuthority("ROLE_USER"))
                : List.of(new SimpleGrantedAuthority("ROLE_USER"));
    }

    @Override
    public String getUsername() {
        return email;
    }

    @Override
    public boolean isAccountNonExpired() {
        return true;
    }

    @Override
    public boolean isAccountNonLocked() {
        return true;
    }

    @Override
    public boolean isCredentialsNonExpired() {
        return true;
    }

    @Override
    public boolean isEnabled() {
        return active;
    }
}
