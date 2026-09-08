package com.easyexchange.backend.account.dto;

import com.easyexchange.backend.account.Account;
import com.easyexchange.backend.account.AccountKind;
import com.easyexchange.backend.common.Money;

public record AccountResponse(
        Long id,
        AccountKind kind,
        String label,
        String accountNumber,
        String balance,
        String targetAmount,
        String colorKey,
        String iconKey,
        boolean archived,
        boolean addressable) {

    public static AccountResponse from(Account account) {
        return new AccountResponse(
                account.getId(),
                account.getKind(),
                account.getLabel(),
                account.getAccountNumber(),
                Money.format(account.getBalance()),
                Money.format(account.getTargetAmount()),
                account.getColorKey(),
                account.getIconKey(),
                account.isArchived(),
                account.getKind().isAddressable());
    }
}
