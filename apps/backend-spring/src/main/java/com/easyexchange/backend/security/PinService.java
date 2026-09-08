package com.easyexchange.backend.security;

import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import com.easyexchange.backend.common.ApiException;
import com.easyexchange.backend.user.User;
import com.easyexchange.backend.user.UserRepository;

/**
 * The transaction PIN.
 *
 * <p>This is the server-side half of what used to be a four-character
 * constant in the Flutter app. The PIN is hashed with the same encoder as
 * the password, verified here, and rate-limited — four digits is a small
 * keyspace, so without a lockout it is guessable in seconds.
 */
@Service
public class PinService {

    private static final int MAX_ATTEMPTS = 5;
    private static final Duration LOCKOUT = Duration.ofMinutes(15);

    /**
     * In-memory because a single instance is what this deployment is, and a
     * lockout that resets on restart is still far better than none. Moves to
     * Redis the day this runs on more than one node.
     */
    private final Map<Long, Attempts> attempts = new ConcurrentHashMap<>();

    private final PasswordEncoder passwordEncoder;
    private final UserRepository userRepository;

    public PinService(PasswordEncoder passwordEncoder, UserRepository userRepository) {
        this.passwordEncoder = passwordEncoder;
        this.userRepository = userRepository;
    }

    private record Attempts(int count, Instant firstAt) {
    }

    public boolean hasPin(User user) {
        return user.getPinHash() != null && !user.getPinHash().isBlank();
    }

    public void setPin(User user, String rawPin) {
        if (rawPin == null || !rawPin.matches("\\d{4}")) {
            throw ApiException.badRequest("Le code PIN doit contenir 4 chiffres.");
        }
        if (isTooObvious(rawPin)) {
            throw ApiException.badRequest("Choisissez un code moins évident (pas 1234, 0000…).");
        }
        user.setPinHash(passwordEncoder.encode(rawPin));
        user.setPinUpdatedAt(Instant.now());
        userRepository.save(user);
        attempts.remove(user.getId());
    }

    /** Four identical digits, or four consecutive ones in either direction. */
    private static boolean isTooObvious(String pin) {
        char[] d = pin.toCharArray();
        boolean allSame = true;
        boolean ascending = true;
        boolean descending = true;
        for (int i = 1; i < d.length; i++) {
            allSame &= d[i] == d[0];
            ascending &= d[i] == d[i - 1] + 1;
            descending &= d[i] == d[i - 1] - 1;
        }
        return allSame || ascending || descending;
    }

    /**
     * Gate for anything that moves money.
     *
     * <p>A user who has not set a PIN yet is asked to set one rather than
     * waved through — the alternative is a security control that silently
     * does nothing, which is what was there before.
     */
    public void requirePin(User user, String suppliedPin) {
        if (!user.isPinEnabled()) {
            return;
        }
        if (!hasPin(user)) {
            throw ApiException.badRequest(
                    "Définissez d'abord votre code PIN dans Paramètres pour confirmer une opération.");
        }
        checkNotLockedOut(user);

        if (suppliedPin == null || suppliedPin.isBlank()) {
            throw ApiException.badRequest("Code PIN requis.");
        }
        if (!passwordEncoder.matches(suppliedPin.trim(), user.getPinHash())) {
            int remaining = recordFailure(user);
            throw ApiException.badRequest(remaining > 0
                    ? "Code PIN incorrect. %d tentative(s) restante(s).".formatted(remaining)
                    : "Code PIN incorrect. Réessayez dans 15 minutes.");
        }
        attempts.remove(user.getId());
    }

    private void checkNotLockedOut(User user) {
        Attempts current = attempts.get(user.getId());
        if (current == null) {
            return;
        }
        if (Duration.between(current.firstAt(), Instant.now()).compareTo(LOCKOUT) > 0) {
            attempts.remove(user.getId());
            return;
        }
        if (current.count() >= MAX_ATTEMPTS) {
            throw ApiException.badRequest("Trop de tentatives. Réessayez dans 15 minutes.");
        }
    }

    /** @return how many attempts are left before the lockout bites. */
    private int recordFailure(User user) {
        Attempts updated = attempts.compute(user.getId(), (id, existing) -> {
            if (existing == null || Duration.between(existing.firstAt(), Instant.now()).compareTo(LOCKOUT) > 0) {
                return new Attempts(1, Instant.now());
            }
            return new Attempts(existing.count() + 1, existing.firstAt());
        });
        return Math.max(0, MAX_ATTEMPTS - updated.count());
    }
}
