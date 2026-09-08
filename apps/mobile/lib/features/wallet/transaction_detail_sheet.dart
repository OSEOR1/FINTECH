import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/transaction.dart';

/// Everything the app already knew about a transaction but never showed.
///
/// The list row has room for a label, a subtitle and an amount; the exact
/// timestamp, the reference, the status and the method all arrived on the
/// wire and had nowhere to go. Tapping a row is how every app in this
/// category surfaces them.
Future<void> showTransactionDetail(BuildContext context, AppTransaction tx) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _TransactionDetailSheet(tx: tx),
  );
}

class _TransactionDetailSheet extends StatelessWidget {
  const _TransactionDetailSheet({required this.tx});

  final AppTransaction tx;

  static const _icons = {
    TransactionKind.recharge: (Icons.call_received, 'emerald'),
    TransactionKind.transferIn: (Icons.call_received, 'emerald'),
    TransactionKind.transferOut: (Icons.call_made, 'rose'),
    TransactionKind.withdrawal: (Icons.call_made, 'rose'),
    TransactionKind.bill: (Icons.bolt, 'amber'),
    TransactionKind.credit: (Icons.smartphone, 'indigo'),
    TransactionKind.fee: (Icons.receipt_long_outlined, 'slate'),
    TransactionKind.move: (Icons.swap_horiz_rounded, 'sky'),
  };

  static const _kindLabels = {
    TransactionKind.recharge: 'Recharge',
    TransactionKind.transferIn: 'Transfert reçu',
    TransactionKind.transferOut: 'Transfert envoyé',
    TransactionKind.withdrawal: 'Retrait',
    TransactionKind.bill: 'Facture',
    TransactionKind.credit: 'Crédit & forfait',
    TransactionKind.fee: 'Frais',
    TransactionKind.move: 'Transfert interne',
  };

  @override
  Widget build(BuildContext context) {
    final (icon, colorKey) = _icons[tx.kind] ?? (Icons.receipt_long_outlined, 'slate');
    final positive = tx.amount > 0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.slate400),
              ),
            ),
            Center(
              child: Column(
                children: [
                  IconTile(icon: icon, colorKey: colorKey, size: 56, iconSize: 25),
                  const SizedBox(height: 12),
                  Text(
                    // A bill settled outside easyExchange moved none of our
                    // money, so showing "-0 FCFA" would be nonsense.
                    tx.isZeroValue ? 'Réglée hors easyExchange' : Formatters.signed(tx.amount),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: tx.isZeroValue ? 15 : 24,
                      fontWeight: FontWeight.w800,
                      color: positive ? AppColors.emerald600 : AppColors.slate900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tx.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  if (tx.status.isNoteworthy) ...[
                    const SizedBox(height: 10),
                    StatusBadge(status: tx.status),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _DetailRow(label: 'Type', value: _kindLabels[tx.kind] ?? '—'),
                  // The exact moment, from the timestamp the API has always
                  // sent — the list used to show a frozen "À l'instant".
                  _DetailRow(label: 'Date', value: Formatters.dateTimeFull(tx.timestamp)),
                  if (tx.meta.isNotEmpty) _DetailRow(label: 'Détail', value: tx.meta),
                  _DetailRow(label: 'Statut', value: tx.status.label),
                  _DetailRow(label: 'Référence', value: tx.ref, copyable: true, last: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Copier la référence'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: tx.ref));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Référence ${tx.ref} copiée')),
                );
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.copyable = false,
    this.last = false,
  });

  final String label;
  final String value;
  final bool copyable;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppColors.slate500, fontSize: 12.5)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    fontFamily: copyable ? 'monospace' : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!last) const Divider(height: 1),
      ],
    );
  }
}
