import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/fade_in.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../state/app_state.dart';
import 'widgets/home_balance_header.dart';
import 'widgets/quick_actions_row.dart';
import 'widgets/quick_services_row.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final recent = appState.transactions.take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: appState.refresh,
        color: AppColors.brand600,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            FadeIn(
              offsetY: 0,
              child: HomeBalanceHeader(
                onNotifications: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Aucune nouvelle notification')),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeIn.staggered(index: 1, child: QuickActionsRow()),
                  const SizedBox(height: 22),
                  FadeIn.staggered(index: 2, child: SectionHeader(title: 'SERVICES', caption: true)),
                  const SizedBox(height: 10),
                  FadeIn.staggered(index: 3, child: QuickServicesRow()),
                  const SizedBox(height: 22),
                  FadeIn.staggered(
                    index: 4,
                    child: SectionHeader(
                      title: 'TRANSACTIONS RÉCENTES',
                      caption: true,
                      actionLabel: 'Voir tout',
                      onAction: () => context.push('/portefeuille'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeIn.staggered(
                    index: 5,
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          for (final (i, tx) in recent.indexed) ...[
                            FadeIn.staggered(index: i + 6, child: TransactionTile(tx: tx)),
                            if (tx != recent.last) const Divider(),
                          ],
                          if (recent.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text('Aucune transaction pour le moment.',
                                  style: TextStyle(color: AppColors.slate400)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
