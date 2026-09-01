package com.easyexchange.backend.wallet.dto;

import java.util.List;

import com.easyexchange.backend.wallet.Operator;

public record OperatorResponse(Long id, String slug, String name, String colorKey, List<CreditPlanResponse> plans) {
    public static OperatorResponse from(Operator operator) {
        return new OperatorResponse(
                operator.getId(), operator.getSlug(), operator.getName(), operator.getColorKey(),
                operator.getPlans().stream().map(CreditPlanResponse::from).toList());
    }
}
