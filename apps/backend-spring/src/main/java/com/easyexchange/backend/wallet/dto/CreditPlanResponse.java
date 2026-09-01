package com.easyexchange.backend.wallet.dto;

import com.easyexchange.backend.common.Money;
import com.easyexchange.backend.wallet.CreditPlan;

public record CreditPlanResponse(Long id, String label, String price, String detail) {
    public static CreditPlanResponse from(CreditPlan plan) {
        return new CreditPlanResponse(plan.getId(), plan.getLabel(), Money.format(plan.getPrice()), plan.getDetail());
    }
}
