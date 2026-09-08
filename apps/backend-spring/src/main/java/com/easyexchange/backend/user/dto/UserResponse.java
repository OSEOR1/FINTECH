package com.easyexchange.backend.user.dto;

import java.math.BigDecimal;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.user.User;

public record UserResponse(
        Long id,
        String name,
        String initials,
        String email,
        String phone,
        String accountNumber,
        String levelLabel,
        Integer kycLevel,
        /**
         * Everything the user owns, across every account and jar. Kept on
         * this payload — rather than removed in favour of /api/accounts/ —
         * so clients written before sub-accounts existed keep working.
         */
        String balance,
        boolean verified,
        boolean pinEnabled,
        boolean twoFaEnabled,
        boolean notificationsEnabled,
        String language,
        String accountType,
        String companyName) {

    /**
     * @param totalBalance the sum of the user's accounts — the caller has to
     *                     supply it, because the balance is no longer a
     *                     column on the user and there is no way to derive it
     *                     from {@code user} alone without a query.
     */
    public static UserResponse from(User user, BigDecimal totalBalance) {
        return new UserResponse(
                user.getId(),
                user.getName(),
                user.getInitials(),
                user.getEmail(),
                user.getPhone(),
                user.getAccountNumber(),
                user.getLevelLabel(),
                user.getKycLevel(),
                Money.format(totalBalance == null ? BigDecimal.ZERO : totalBalance),
                user.isVerified(),
                user.isPinEnabled(),
                user.isTwoFaEnabled(),
                user.isNotificationsEnabled(),
                user.getLanguage(),
                user.getAccountType().toWire(),
                user.getCompanyName());
    }
}
