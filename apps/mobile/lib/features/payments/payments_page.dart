import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/icon_tile.dart';
import '../../data/models/invoice.dart';
import '../../state/app_state.dart';

class _Item {
  const _Item(this.name, this.desc, this.code, this.colorKey, this.route);
  final String name;
  final String desc;
  final String code;
  final String colorKey;
  final String route;
}

class _Group {
  const _Group(this.title, this.items);
  final String title;
  final List<_Item> items;
}

const _groups = [
  _Group('Mobile money', [
    _Item('Flooz — Moov Togo', 'Recharge & transfert', 'FL', 'amber', '/recharge'),
    _Item('T-Money — Togocel', 'Recharge & transfert', 'TM', 'sky', '/recharge'),
    _Item('Wave', 'Recharge & transfert', 'WV', 'emerald', '/recharge'),
  ]),
  _Group('Factures', [
    _Item('CEET — Électricité', 'Paiement facture', 'CE', 'rose', '/factures'),
    _Item('YAS — Eau', 'Paiement facture', 'YS', 'cyan', '/factures'),
  ]),
  _Group('Crédit & data', [
    _Item('Togocel — Crédit', 'Crédit & forfait data', 'TG', 'indigo', '/credit'),
    _Item('Moov — Crédit', 'Crédit & forfait data', 'MV', 'amber', '/credit'),
  ]),
];

class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final due = appState.invoices.where((i) => i.status == InvoiceStatus.due).toList();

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
                        const Text('Factures à régler', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                        GestureDetector(
                          onTap: () => context.push('/factures'),
                          child: const Text('Voir tout', style: TextStyle(color: AppColors.brand600, fontSize: 12.5, fontWeight: FontWeight.w600)),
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
            for (final group in _groups) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 4),
                child: Text(
                  group.title.toUpperCase(),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate400, letterSpacing: 0.4),
                ),
              ),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: [
                    for (final item in group.items) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CodeTile(code: item.code, colorKey: item.colorKey, size: 42),
                        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: Text(item.desc, style: const TextStyle(fontSize: 12)),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.slate300),
                        onTap: () => context.push(
                          item.route == '/recharge' ? '/recharge?method=${Uri.encodeComponent(item.name)}' : item.route,
                        ),
                      ),
                      if (item != group.items.last) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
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
            CodeTile(code: invoice.provider.substring(0, 2).toUpperCase(), colorKey: invoice.colorKey, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(invoice.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text('Échéance ${invoice.dueDate}', style: const TextStyle(fontSize: 11.5, color: AppColors.slate400)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
