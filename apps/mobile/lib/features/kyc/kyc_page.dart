import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/kyc_level.dart';
import '../../state/app_state.dart';

class KycPage extends StatelessWidget {
  const KycPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user!;

    return Scaffold(
      appBar: AppBar(title: const Text('Vérification d\'identité')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: AppColors.emerald50, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_outlined, color: AppColors.emerald600, size: 18),
                      const SizedBox(width: 8),
                      Text('${user.levelLabel} actif', style: const TextStyle(color: AppColors.emerald600, fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Niveaux de vérification', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 10),
                for (final level in appState.kycLevels) _KycLevelCard(level: level),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sécurité du compte', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 6),
                _SecurityRow(
                  label: 'Code PIN',
                  desc: 'Requis pour valider vos transactions',
                  value: user.pinEnabled,
                  onChanged: () => appState.toggleSecurity('pinEnabled'),
                ),
                const Divider(),
                _SecurityRow(
                  label: 'Authentification 2FA (SMS)',
                  desc: 'Code de vérification envoyé par SMS',
                  value: user.twoFaEnabled,
                  onChanged: () => appState.toggleSecurity('twoFaEnabled'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KycLevelCard extends StatelessWidget {
  const _KycLevelCard({required this.level});
  final KycLevel level;

  @override
  Widget build(BuildContext context) {
    final (borderColor, badgeBg, badgeFg, badgeLabel) = switch (level.status) {
      KycLevelStatus.verified => (AppColors.emerald600.withValues(alpha: 0.4), AppColors.emerald50, AppColors.emerald600, '✓ Vérifié'),
      KycLevelStatus.active => (AppColors.brand400, AppColors.brand50, AppColors.brand700, 'Actif'),
      KycLevelStatus.incomplete => (AppColors.slate200, AppColors.slate100, AppColors.slate500, 'Non complété'),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(border: Border.all(color: borderColor), borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(level.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    const SizedBox(height: 2),
                    Text(level.detail, style: const TextStyle(color: AppColors.slate500, fontSize: 11.5)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(999)),
                child: Text(badgeLabel, style: TextStyle(color: badgeFg, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          if (level.status == KycLevelStatus.incomplete) ...[
            const SizedBox(height: 10),
            // There is no document-upload endpoint and no way to advance a
            // level from the app, so this says what actually has to happen
            // instead of a button that only ever shows a toast.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 15, color: AppColors.slate500),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Vérification en agence pour le moment : présentez votre pièce '
                      "d'identité dans un point easyExchange pour passer à ce niveau.",
                      style: TextStyle(color: AppColors.slate500, fontSize: 11.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SecurityRow extends StatelessWidget {
  const _SecurityRow({required this.label, required this.desc, required this.value, required this.onChanged});

  final String label;
  final String desc;
  final bool value;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                Text(desc, style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (_) => onChanged(),
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.brand600,
          ),
        ],
      ),
    );
  }
}
