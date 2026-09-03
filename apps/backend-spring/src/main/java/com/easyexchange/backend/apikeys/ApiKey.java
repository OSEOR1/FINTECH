package com.easyexchange.backend.apikeys;

import java.time.Instant;

import com.easyexchange.backend.user.User;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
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

/** An integration key a business account can use to plug easyExchange into
 * its own checkout/POS. The full value is only ever returned once, at
 * creation time — persisted here so it can still be validated later, but
 * never re-served in full by the list endpoint. */
@Entity
@Table(name = "api_keys")
@Getter
@Setter
@NoArgsConstructor
public class ApiKey {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "owner_id", nullable = false)
    private User owner;

    @Column(nullable = false)
    private String label;

    @Column(name = "key_value", nullable = false, unique = true)
    private String value;

    @Column(nullable = false)
    private boolean active = true;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public ApiKey(User owner, String label, String value) {
        this.owner = owner;
        this.label = label;
        this.value = value;
    }

    @PrePersist
    void onCreate() {
        if (createdAt == null) {
            createdAt = Instant.now();
        }
    }

    public String getMasked() {
        String last4 = value.length() >= 4 ? value.substring(value.length() - 4) : value;
        return "ex_live_••••••••••••" + last4;
    }
}
