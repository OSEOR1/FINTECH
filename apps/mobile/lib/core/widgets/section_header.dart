import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction, this.caption = false});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Small uppercase tracked-letter label style (used on the mobile home
  /// screen for SERVICES / TRANSACTIONS RÉCENTES) instead of a bold heading.
  final bool caption;

  @override
  Widget build(BuildContext context) {
    final titleStyle = caption
        ? const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.slate500,
            letterSpacing: 0.5,
          )
        : const TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: titleStyle),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: const TextStyle(color: AppColors.brand600, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
      ],
    );
  }
}
