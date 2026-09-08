import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/text/initials.dart';
import '../../state/app_state.dart';

class CreditPage extends StatelessWidget {
  const CreditPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Crédit & forfaits')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          for (final op in appState.operators) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CodeTile(code: initialsOf(op.id), colorKey: op.colorKey, size: 40),
                      const SizedBox(width: 10),
                      Expanded(child: Text(op.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.5,
                    children: op.plans.map((plan) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          showConfirmPinSheet(
                            context,
                            title: plan.label,
                            summaryLabel: op.name,
                            amount: plan.price,
                            confirmLabel: "Confirmer l'achat",
                            onConfirm: (pin) async {
                              final res = await appState.buyPlan(op.id, plan.id, pin: pin);
                              return res == null ? null : (ref: res.ref);
                            },
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.slate200),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(plan.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                              Text(plan.detail, style: const TextStyle(color: AppColors.slate400, fontSize: 10.5)),
                              Text(Formatters.cfa(plan.price),
                                  style: const TextStyle(color: AppColors.brand700, fontWeight: FontWeight.w800, fontSize: 13)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
