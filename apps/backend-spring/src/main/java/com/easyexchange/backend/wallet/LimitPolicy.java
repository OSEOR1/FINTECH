package com.easyexchange.backend.wallet;

import java.math.BigDecimal;

import org.springframework.stereotype.Component;

import com.easyexchange.backend.user.User;

/**
 * What a user is allowed to move, by KYC tier.
 *
 * <p>The tiers were already described to users on the KYC screen ("Dépôt
 * 50 000 / jour", "500 000 / jour", "Plafonds illimités") and enforced
 * nowhere — every account got the same flat 200 000 per-transaction check
 * regardless of level. This is the single place those numbers now live, so
 * the copy and the rule cannot drift apart again.
 *
 * <p>The caps are daily totals, not per-transaction limits. That distinction
 * was the bug: four transfers of 199 000 in one afternoon used to pass while
 * the error message claimed a daily ceiling.
 */
@Component
public class LimitPolicy {

    /** Sentinel for "no ceiling" — level 3 and above. */
    public static final BigDecimal UNLIMITED = null;

    public static final BigDecimal TRANSFER_FEE = new BigDecimal("250");
    public static final BigDecimal WITHDRAWAL_FEE = new BigDecimal("100");

    private static final BigDecimal TIER_1 = new BigDecimal("50000");
    private static final BigDecimal TIER_2 = new BigDecimal("500000");

    /** Total that may leave the account in a rolling day, fees included. */
    public BigDecimal dailyOutboundCap(User user) {
        return capFor(user);
    }

    /** Total that may be credited in a rolling day. */
    public BigDecimal dailyInboundCap(User user) {
        return capFor(user);
    }

    private BigDecimal capFor(User user) {
        int level = user.getKycLevel() == null ? 1 : user.getKycLevel();
        return switch (level) {
            case 1 -> TIER_1;
            case 2 -> TIER_2;
            default -> UNLIMITED;
        };
    }

    /**
     * @param alreadyToday how much has already moved in that direction today
     * @param amount       what this operation would add
     */
    public boolean wouldExceed(BigDecimal cap, BigDecimal alreadyToday, BigDecimal amount) {
        if (cap == UNLIMITED) {
            return false;
        }
        return alreadyToday.add(amount).compareTo(cap) > 0;
    }

    public BigDecimal remaining(BigDecimal cap, BigDecimal alreadyToday) {
        if (cap == UNLIMITED) {
            return null;
        }
        BigDecimal left = cap.subtract(alreadyToday);
        return left.signum() < 0 ? BigDecimal.ZERO : left;
    }
}
