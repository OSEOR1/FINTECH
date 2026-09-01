package com.easyexchange.backend.config;

import java.math.BigDecimal;
import java.util.List;

import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import com.easyexchange.backend.wallet.CreditPlan;
import com.easyexchange.backend.wallet.CreditPlanRepository;
import com.easyexchange.backend.wallet.KycLevel;
import com.easyexchange.backend.wallet.KycLevelRepository;
import com.easyexchange.backend.wallet.Operator;
import com.easyexchange.backend.wallet.OperatorRepository;

/**
 * Seeds the global catalog on startup: telecom operators, credit plans and KYC levels.
 * Idempotent, mirrors the Django "seed_catalog" management command.
 */
@Component
public class CatalogSeeder implements CommandLineRunner {

    private record PlanSeed(String label, String price, String detail) {
    }

    private record OperatorSeed(String slug, String name, String colorKey, List<PlanSeed> plans) {
    }

    private static final List<OperatorSeed> OPERATORS = List.of(
            new OperatorSeed("togocel", "Togocel — Crédit & forfaits", "indigo", List.of(
                    new PlanSeed("Crédit de communication", "1000", "Crédit direct"),
                    new PlanSeed("Crédit de communication", "2000", "Crédit direct"),
                    new PlanSeed("Forfait Internet 5 Go", "3000", "Valable 30 jours"),
                    new PlanSeed("Forfait Internet 10 Go", "5000", "Valable 30 jours"))),
            new OperatorSeed("moov", "Moov Togo — Crédit & forfaits", "amber", List.of(
                    new PlanSeed("Crédit de communication", "1000", "Crédit direct"),
                    new PlanSeed("Crédit de communication", "2000", "Crédit direct"),
                    new PlanSeed("Forfait Internet 5 Go", "2800", "Valable 30 jours"),
                    new PlanSeed("Forfait Internet 10 Go", "4800", "Valable 30 jours"))));

    private record KycLevelSeed(int level, String title, String detail) {
    }

    private static final List<KycLevelSeed> KYC_LEVELS = List.of(
            new KycLevelSeed(1, "Niveau 1 — Basique", "Numéro de téléphone · Dépôt 50 000 / jour"),
            new KycLevelSeed(2, "Niveau 2 — Intermédiaire", "CNI / Passeport · Dépôt 500 000 / jour"),
            new KycLevelSeed(3, "Niveau 3 — Avancé", "Justificatif domicile · Plafonds illimités"));

    private final OperatorRepository operatorRepository;
    private final CreditPlanRepository creditPlanRepository;
    private final KycLevelRepository kycLevelRepository;

    public CatalogSeeder(
            OperatorRepository operatorRepository,
            CreditPlanRepository creditPlanRepository,
            KycLevelRepository kycLevelRepository) {
        this.operatorRepository = operatorRepository;
        this.creditPlanRepository = creditPlanRepository;
        this.kycLevelRepository = kycLevelRepository;
    }

    @Override
    @Transactional
    public void run(String... args) {
        for (OperatorSeed seed : OPERATORS) {
            Operator operator = operatorRepository.findBySlug(seed.slug()).orElseGet(Operator::new);
            operator.setSlug(seed.slug());
            operator.setName(seed.name());
            operator.setColorKey(seed.colorKey());
            operator = operatorRepository.save(operator);

            for (PlanSeed planSeed : seed.plans()) {
                BigDecimal price = new BigDecimal(planSeed.price());
                CreditPlan plan = creditPlanRepository
                        .findByOperatorAndLabelAndPrice(operator, planSeed.label(), price)
                        .orElseGet(CreditPlan::new);
                plan.setOperator(operator);
                plan.setLabel(planSeed.label());
                plan.setPrice(price);
                plan.setDetail(planSeed.detail());
                creditPlanRepository.save(plan);
            }
        }

        for (KycLevelSeed seed : KYC_LEVELS) {
            KycLevel level = kycLevelRepository.findByLevel(seed.level()).orElseGet(KycLevel::new);
            level.setLevel(seed.level());
            level.setTitle(seed.title());
            level.setDetail(seed.detail());
            kycLevelRepository.save(level);
        }
    }
}
