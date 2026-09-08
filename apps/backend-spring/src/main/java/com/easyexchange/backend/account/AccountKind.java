package com.easyexchange.backend.account;

import com.easyexchange.backend.common.ApiException;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * What a ledger row is for.
 *
 * <p>The distinction that matters is <em>addressability</em>: MAIN and SUB
 * both carry an account number, so money can arrive at them from outside.
 * A JAR is an envelope inside its owner's money — it has no number, and the
 * only way in or out is a move from another account of the same user.
 */
public enum AccountKind {

    /** The account created with the user. Exactly one per user, never deleted. */
    MAIN("main"),

    /** A second addressable ledger — "the account for my side business". */
    SUB("sub"),

    /** A Wise-style envelope. Not addressable from outside. */
    JAR("jar");

    private final String code;

    AccountKind(String code) {
        this.code = code;
    }

    @JsonValue
    public String toWire() {
        return code;
    }

    /** Only SUB and JAR can be created by a user; MAIN comes with the account. */
    public static AccountKind fromCreatableWire(String wire) {
        if (wire == null) {
            throw ApiException.badRequest("Type de compte invalide.");
        }
        return switch (wire.trim().toLowerCase()) {
            case "sub" -> SUB;
            case "jar" -> JAR;
            default -> throw ApiException.badRequest("Type de compte invalide.");
        };
    }

    /** True when something outside easyExchange can pay into this account. */
    public boolean isAddressable() {
        return this != JAR;
    }
}
