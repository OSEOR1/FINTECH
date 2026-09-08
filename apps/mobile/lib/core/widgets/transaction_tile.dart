import 'package:flutter/material.dart';

import '../../data/models/transaction.dart';
import '../../features/wallet/transaction_detail_sheet.dart';
import '../format/formatters.dart';
import '../theme/app_colors.dart';
import 'icon_tile.dart';
import 'status_badge.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.tx, this.onTap});

  final AppTransaction tx;

  /// Defaults to opening the detail sheet. Overridable so a screen that
  /// wants a different destination isn't forced to reimplement the row.
  final VoidCallback? onTap;

  static const _iconMap = {
    TransactionKind.recharge: (Icons.call_received, 'emerald'),
    TransactionKind.transferIn: (Icons.call_received, 'emerald'),
    TransactionKind.transferOut: (Icons.call_made, 'rose'),
    TransactionKind.withdrawal: (Icons.call_made, 'rose'),
    TransactionKind.bill: (Icons.bolt, 'amber'),
    TransactionKind.credit: (Icons.smartphone, 'indigo'),
    TransactionKind.fee: (Icons.receipt_long_outlined, 'slate'),
    TransactionKind.move: (Icons.swap_horiz_rounded, 'sky'),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, colorKey) = _iconMap[tx.kind] ?? (Icons.receipt_long_outlined, 'slate');
    final positive = tx.amount > 0;

    // The subtitle is the moment it happened, formatted now — the API's
    // `meta` used to carry a relative time that froze at creation, so every
    // row in the history read "À l'instant" forever. `meta` is still shown
    // when it says something the timestamp doesn't.
    final when = Formatters.relative(tx.timestamp);
    final subtitle = tx.meta.isEmpty ? when : '$when · ${tx.meta}';

    return InkWell(
      onTap: onTap ?? () => showTransactionDetail(context, tx),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            IconTile(icon: icon, colorKey: colorKey, size: 40, iconSize: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.slate400, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  // A zero-value row is a bill settled elsewhere; "-0" would
                  // read as a bug rather than as a record.
                  tx.isZeroValue ? '—' : Formatters.signed(tx.amount),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: positive ? AppColors.emerald600 : AppColors.slate900,
                  ),
                ),
                // Only the states worth acting on get a badge. Before this,
                // a failed or suspect transaction looked exactly like a
                // successful one.
                if (tx.status.isNoteworthy) ...[
                  const SizedBox(height: 3),
                  StatusBadge(status: tx.status),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
