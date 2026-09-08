package com.easyexchange.backend.wallet;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import java.time.LocalDate;

import org.junit.jupiter.api.Test;

import com.easyexchange.backend.user.User;

/**
 * The daily caps were the bug, not the numbers.
 *
 * <p>Every account used to get a flat 200 000 per-*transaction* check while
 * the KYC screen advertised per-*day* ceilings of 50 000 and 500 000. Four
 * transfers of 199 000 in one afternoon all passed, and the refusal message
 * claimed a daily ceiling that nothing was tracking.
 */
class LimitPolicyTest {

    private final LimitPolicy limits = new LimitPolicy();

    private static User atKycLevel(int level) {
        User user = new User();
        user.setKycLevel(level);
        return user;
    }

    private static BigDecimal cfa(String amount) {
        return new BigDecimal(amount);
    }

    @Test
    void tiersMatchTheCopyShownOnTheKycScreen() {
        assertThat(limits.dailyOutboundCap(atKycLevel(1))).isEqualByComparingTo(cfa("50000"));
        assertThat(limits.dailyOutboundCap(atKycLevel(2))).isEqualByComparingTo(cfa("500000"));
        assertThat(limits.dailyOutboundCap(atKycLevel(3))).isNull();
    }

    @Test
    void aMissingKycLevelIsTreatedAsTheMostRestrictive() {
        User user = new User();
        user.setKycLevel(null);
        assertThat(limits.dailyOutboundCap(user)).isEqualByComparingTo(cfa("50000"));
    }

    @Test
    void theCapIsARunningTotalRatherThanAPerTransactionCheck() {
        BigDecimal cap = limits.dailyOutboundCap(atKycLevel(1));

        // Neither operation exceeds the ceiling on its own; together they do.
        assertThat(limits.wouldExceed(cap, cfa("0"), cfa("30000"))).isFalse();
        assertThat(limits.wouldExceed(cap, cfa("30000"), cfa("30000"))).isTrue();
    }

    @Test
    void spendingExactlyTheCapIsAllowed() {
        BigDecimal cap = limits.dailyOutboundCap(atKycLevel(1));
        assertThat(limits.wouldExceed(cap, cfa("20000"), cfa("30000"))).isFalse();
        assertThat(limits.wouldExceed(cap, cfa("20000"), cfa("30001"))).isTrue();
    }

    @Test
    void anUnlimitedTierNeverRefuses() {
        BigDecimal cap = limits.dailyOutboundCap(atKycLevel(3));
        assertThat(limits.wouldExceed(cap, cfa("9999999"), cfa("9999999"))).isFalse();
        assertThat(limits.remaining(cap, cfa("100"))).isNull();
    }

    @Test
    void remainingNeverGoesNegative() {
        BigDecimal cap = limits.dailyOutboundCap(atKycLevel(1));
        // A cap can be lowered (a KYC downgrade) after money has already
        // moved, so "already spent" can exceed it. Reporting "-10 000 left"
        // in a French error message would be worse than useless.
        assertThat(limits.remaining(cap, cfa("60000"))).isEqualByComparingTo(BigDecimal.ZERO);
    }

    @Test
    void feesAreTheSameOnBothSidesOfTheWire() {
        // The mobile app reads these from GET /api/config/ rather than
        // holding its own copy, which is how the two used to drift.
        assertThat(LimitPolicy.TRANSFER_FEE).isEqualByComparingTo(cfa("250"));
        assertThat(LimitPolicy.WITHDRAWAL_FEE).isEqualByComparingTo(cfa("100"));
    }

    @Test
    void recurrenceAdvancesTheDeadlineByOnePeriod() {
        LocalDate base = LocalDate.of(2026, 1, 31);

        assertThat(Invoice.Recurrence.NONE.next(base)).isNull();
        assertThat(Invoice.Recurrence.WEEKLY.next(base)).isEqualTo(LocalDate.of(2026, 2, 7));
        // February has no 31st; plusMonths clamps to the last valid day
        // rather than rolling into March.
        assertThat(Invoice.Recurrence.MONTHLY.next(base)).isEqualTo(LocalDate.of(2026, 2, 28));
        assertThat(Invoice.Recurrence.QUARTERLY.next(base)).isEqualTo(LocalDate.of(2026, 4, 30));
        assertThat(Invoice.Recurrence.YEARLY.next(base)).isEqualTo(LocalDate.of(2027, 1, 31));
    }

    @Test
    void unknownRecurrenceWireValuesFallBackToOneOff() {
        assertThat(Invoice.Recurrence.fromWire(null)).isEqualTo(Invoice.Recurrence.NONE);
        assertThat(Invoice.Recurrence.fromWire("")).isEqualTo(Invoice.Recurrence.NONE);
        assertThat(Invoice.Recurrence.fromWire("fortnightly")).isEqualTo(Invoice.Recurrence.NONE);
        assertThat(Invoice.Recurrence.fromWire("MONTHLY")).isEqualTo(Invoice.Recurrence.MONTHLY);
    }

    @Test
    void anInvoiceIsOverdueOnlyWhileItIsStillDue() {
        Invoice invoice = new Invoice();
        invoice.setDueOn(LocalDate.now().minusDays(1));
        invoice.setStatus(Invoice.Status.DUE);
        assertThat(invoice.isOverdue()).isTrue();

        // Paying it must clear the flag, or the banner would nag forever.
        invoice.setStatus(Invoice.Status.PAID);
        assertThat(invoice.isOverdue()).isFalse();

        invoice.setStatus(Invoice.Status.DUE);
        invoice.setDueOn(null);
        assertThat(invoice.isOverdue()).isFalse();
    }
}
