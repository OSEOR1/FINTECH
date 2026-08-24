import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({super.key});

  static const _actions = [
    (icon: Icons.add_rounded, label: 'Recharger', colorKey: 'brand', route: '/recharge'),
    (icon: Icons.send_rounded, label: 'Envoyer', colorKey: 'emerald', route: '/transferts/envoyer'),
    (icon: Icons.file_download_outlined, label: 'Retirer', colorKey: 'amber', route: '/retrait'),
    (icon: Icons.description_outlined, label: 'Payer', colorKey: 'rose', route: '/paiements'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: _actions.map((a) {
        final (bg, fg) = AppColors.tile(a.colorKey);
        return InkWell(
          onTap: () => context.push(a.route),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  child: Icon(a.icon, color: fg, size: 24),
                ),
                const SizedBox(height: 6),
                Text(a.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
