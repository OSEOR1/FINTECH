import 'package:flutter/material.dart';
import '../../data/models/transaction.dart';
import '../theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      TransactionStatus.valide => (AppColors.emerald50, AppColors.emerald600),
      TransactionStatus.paye => (AppColors.emerald50, AppColors.emerald600),
      TransactionStatus.enCours => (AppColors.amber50, AppColors.amber700),
      TransactionStatus.suspect => (AppColors.rose50, AppColors.rose600),
      TransactionStatus.echoue => (AppColors.rose50, AppColors.rose600),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(status.label, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.colorKey = 'slate'});

  final String label;
  final String colorKey;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorKey == 'slate'
        ? (AppColors.slate100, AppColors.slate600)
        : colorKey == 'emerald'
            ? (AppColors.emerald50, AppColors.emerald600)
            : AppColors.tile(colorKey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}
