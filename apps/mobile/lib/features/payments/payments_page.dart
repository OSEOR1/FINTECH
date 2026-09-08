import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/text/initials.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/icon_tile.dart';
import '../../data/models/invoice.dart';
import '../../state/app_state.dart';

/// Billers the app can pre-fill a new invoice for.
///
/// Unlike the operators above these are not in the API — there is no biller
/// integration, so this is the shortlist of who people in Lomé actually owe.
/// Tapping one opens the invoice sheet with the provider already filled in,
/// which is the difference between a shortcut and a decorative tile.
const _billers = [
  (name: 'CEET', category: 'Électricité', code: 'CE', colorKey: 'rose'),
  (name: 'TdE', category: 'Eau', code: 'TD', colorKey: 'cyan'),
  (name: 'Togocom', category: 'Internet', code: 'TG', colorKey: 'indigo'),
];

class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final due = appState.invoices
        .where((i) => i.status == InvoiceStatus.due && !i.isReceivable)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Paiements & services')),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: appState.refresh,
        color: AppColors.brand600,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            if (due.isNotEmpty) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Factures à régler',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                        GestureDetector(
                          onTap: () => context.push('/factures'),
                          child: const Text('Voir tout',
                              style: TextStyle(
                                  color: AppColors.brand600,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final inv in due) _InvoiceRow(invoice: inv),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Mobile money comes from the API rather than a hardcoded list —
            // adding an operator server-side used to leave this screen
            // showing the old three while the Crédit page showed the new set.
            if (appState.operators.isNotEmpty) ...[
              const _GroupLabel('Mobile money'),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: [
                    for (final (i, op) in appState.operators.indexed) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CodeTile(code: initialsOf(op.id), colorKey: op.colorKey, size: 42),
                        title: Text(op.name,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: const Text('Recharge & transfert', style: TextStyle(fontSize: 12)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.slate300),
                        onTap: () => context.push('/recharge?method=${Uri.encodeComponent(op.name)}'),
                      ),
                      if (i < appState.operators.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const _GroupLabel('Crédit & data'),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: [
                    for (final (i, op) in appState.operators.indexed) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CodeTile(code: initialsOf(op.id), colorKey: op.colorKey, size: 42),
                        title: Text('${op.name} — Crédit',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: Text('${op.plans.length} forfait${op.plans.length == 1 ? '' : 's'}',
                            style: const TextStyle(fontSize: 12)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.slate300),
                        onTap: () => context.push('/credit'),
                      ),
                      if (i < appState.operators.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            const _GroupLabel('Factures'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Column(
                children: [
                  for (final (i, biller) in _billers.indexed) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CodeTile(code: biller.code, colorKey: biller.colorKey, size: 42),
                      title: Text('${biller.name} — ${biller.category}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      subtitle: const Text('Enregistrer une facture', style: TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.chevron_right, color: AppColors.slate300),
                      onTap: () => context.push(
                        '/factures?provider=${Uri.encodeComponent(biller.name)}'
                        '&category=${Uri.encodeComponent(biller.category)}',
                      ),
                    ),
                    if (i < _billers.length - 1) const Divider(height: 1),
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

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate400, letterSpacing: 0.4),
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/factures'),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            CodeTile(code: initialsOf(invoice.provider), colorKey: invoice.colorKey, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(invoice.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(
                    Formatters.dueLabel(invoice.dueOn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: invoice.overdue ? AppColors.rose600 : AppColors.slate400,
                      fontWeight: invoice.overdue ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // A list of bills with no figures on it was not much of a list.
            Text(Formatters.cfa(invoice.amount),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
