package com.easyexchange.backend.user.dto;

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
        String balance,
        boolean verified,
        boolean pinEnabled,
        boolean twoFaEnabled,
        boolean notificationsEnabled,
        String language,
        String accountType,
        String companyName) {

    public static UserResponse from(User user) {
        return new UserResponse(
                user.getId(),
                user.getName(),
                user.getInitials(),
                user.getEmail(),
                user.getPhone(),
                user.getAccountNumber(),
                user.getLevelLabel(),
                user.getKycLevel(),
                Money.format(user.getBalance()),
                user.isVerified(),
                user.isPinEnabled(),
                user.isTwoFaEnabled(),
                user.isNotificationsEnabled(),
                user.getLanguage(),
                user.getAccountType().toWire(),
                user.getCompanyName());
    }
}
