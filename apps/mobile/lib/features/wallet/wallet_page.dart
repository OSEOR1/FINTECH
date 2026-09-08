import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/fade_in.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../data/models/transaction.dart';
import '../../state/app_state.dart';
import '../dashboard/widgets/home_balance_header.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  String _query = '';
  TransactionKind? _filter;

  static const _filters = <(String, TransactionKind?)>[
    ('Tout', null),
    ('Reçus', TransactionKind.transferIn),
    ('Envoyés', TransactionKind.transferOut),
    ('Recharges', TransactionKind.recharge),
    ('Factures', TransactionKind.bill),
    ('Retraits', TransactionKind.withdrawal),
    // Buying a forfait produces a `credit` row, which used to appear under
    // "Tout" and match no filter at all.
    ('Crédit', TransactionKind.credit),
    ('Frais', TransactionKind.fee),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final filtered = appState.transactions.where((t) {
      final matchesFilter = _filter == null || t.kind == _filter;
      final matchesQuery = _query.isEmpty || t.label.toLowerCase().contains(_query.toLowerCase());
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mon portefeuille')),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: appState.refresh,
        color: AppColors.brand600,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const HomeBalanceHeader(),
            const SizedBox(height: 18),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher une transaction...',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final (label, kind) = _filters[i];
                  final selected = _filter == kind;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = kind),
                    selectedColor: AppColors.brand600,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.slate600,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    backgroundColor: AppColors.slate100,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text('Aucune transaction trouvée.', style: TextStyle(color: AppColors.slate400)),
                    ),
                  for (final (i, tx) in filtered.indexed) ...[
                    FadeIn.staggered(index: i, child: TransactionTile(tx: tx)),
                    if (i < filtered.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
