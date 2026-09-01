package com.easyexchange.backend.wallet;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

public interface CreditPlanRepository extends JpaRepository<CreditPlan, Long> {
    Optional<CreditPlan> findByOperatorAndLabelAndPrice(Operator operator, String label, java.math.BigDecimal price);

    List<CreditPlan> findByOperator(Operator operator);
}
