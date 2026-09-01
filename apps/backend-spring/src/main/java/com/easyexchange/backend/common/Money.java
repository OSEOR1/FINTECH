package com.easyexchange.backend.common;

import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * DRF's DecimalField serializes decimals as fixed-scale strings (e.g. "25000.00").
 * This keeps the JSON payload byte-for-byte compatible with what the Django backend used to return.
 */
public final class Money {

    private Money() {
    }

    public static String format(BigDecimal value) {
        if (value == null) {
            return null;
        }
        return value.setScale(2, RoundingMode.HALF_UP).toPlainString();
    }
}
