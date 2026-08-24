import 'package:flutter/material.dart';
import '../../data/models/transaction.dart';
import '../format/formatters.dart';
import '../theme/app_colors.dart';
import 'icon_tile.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.tx});

  final AppTransaction tx;

  static const _iconMap = {
    TransactionKind.recharge: (Icons.call_received, 'emerald'),
    TransactionKind.transferIn: (Icons.call_received, 'emerald'),
    TransactionKind.transferOut: (Icons.call_made, 'rose'),
    TransactionKind.withdrawal: (Icons.call_made, 'rose'),
    TransactionKind.bill: (Icons.bolt, 'amber'),
    TransactionKind.credit: (Icons.smartphone, 'indigo'),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, colorKey) = _iconMap[tx.kind]!;
    final positive = tx.amount >= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          IconTile(icon: icon, colorKey: colorKey, size: 40, iconSize: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(tx.meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.slate400, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            Formatters.signed(tx.amount),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: positive ? AppColors.emerald600 : AppColors.slate900,
            ),
          ),
        ],
      ),
    );
  }
}
