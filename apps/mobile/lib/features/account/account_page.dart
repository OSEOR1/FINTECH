import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_card.dart';
import '../../state/app_state.dart';
import '../../state/auth_state.dart';
import '../accounts/account_switcher_sheet.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user!;

    return Scaffold(
      appBar: AppBar(title: const Text('Compte')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                AppAvatar(initials: user.initials, size: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.isBusiness && (user.companyName?.isNotEmpty ?? false)
                                  ? user.companyName!
                                  : user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                            ),
                          ),
                          if (user.isBusiness)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.brand50,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'ENTREPRISE',
                                style: TextStyle(
                                  color: AppColors.brand700,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.isBusiness ? '${user.name} · ${user.accountNumber}' : '${user.levelLabel} · ${user.accountNumber}',
                        style: const TextStyle(color: AppColors.slate400, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            onTap: () => context.push('/kyc'),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: AppColors.emerald50, shape: BoxShape.circle),
                  child: const Icon(Icons.verified_user_outlined, color: AppColors.emerald600, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Vérification d'identité",
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      // The user's actual level. This line used to be the
                      // literal string "Niveau intermédiaire actif", sitting
                      // a few lines below the real one.
                      Text(user.levelLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.slate400, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.slate300),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              children: [
                // Switching account and opening a second one used to be
                // reachable only by tapping the balance on the dashboard —
                // discoverable if you happen to try it, invisible otherwise.
                _MenuTile(
                  icon: Icons.wallet_outlined,
                  label: 'Mes comptes',
                  subtitle: _accountsSubtitle(appState),
                  onTap: () => showAccountSwitcher(context),
                ),
                const Divider(height: 1),
                _MenuTile(icon: Icons.account_balance_wallet_outlined, label: 'Mon portefeuille', onTap: () => context.push('/portefeuille')),
                const Divider(height: 1),
                _MenuTile(
                  icon: Icons.savings_outlined,
                  label: 'Mes caisses',
                  subtitle: appState.hasJars
                      ? '${appState.jars.length} caisse${appState.jars.length == 1 ? '' : 's'} · '
                          '${Formatters.cfa(appState.jars.fold<num>(0, (s, j) => s + j.balance))}'
                      : 'Mettre de l’argent de côté',
                  onTap: () => context.push('/caisses'),
                ),
                const Divider(height: 1),
                _MenuTile(icon: Icons.sim_card_outlined, label: 'Crédit & forfaits', onTap: () => context.push('/credit')),
                const Divider(height: 1),
                _MenuTile(icon: Icons.receipt_long_outlined, label: 'Factures', onTap: () => context.push('/factures')),
                const Divider(height: 1),
                _MenuTile(icon: Icons.settings_outlined, label: 'Paramètres', onTap: () => context.push('/parametres')),
              ],
            ),
          ),
          // Business-only surfaces — surfaced from Compte for parity with the
          // dedicated pages the web app added.
          if (user.isBusiness) ...[
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.groups_2_outlined,
                    label: 'Équipe',
                    onTap: () => context.push('/entreprise/equipe'),
                  ),
                  const Divider(height: 1),
                  _MenuTile(
                    icon: Icons.vpn_key_outlined,
                    label: "Clés d'API",
                    onTap: () => context.push('/entreprise/api'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: _MenuTile(
              icon: Icons.logout_rounded,
              label: 'Se déconnecter',
              danger: true,
              onTap: () => _confirmLogout(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Names the account the app is currently acting as, and hints that there is
/// more than one when there is — the row is the only place on this tab that
/// says which ledger everything else is showing.
String _accountsSubtitle(AppState appState) {
  final active = appState.activeAccount;
  final others = appState.switchableAccounts.length - 1;
  final label = active?.label ?? 'Compte principal';
  if (others <= 0) return label;
  return '$label · $others autre${others == 1 ? '' : 's'}';
}

/// Clearing the session drops every cached balance and transaction, so it
/// asks first rather than firing on a stray tap.
Future<void> _confirmLogout(BuildContext context) async {
  final auth = context.read<AuthState>();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Se déconnecter ?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      content: const Text(
        'Vous devrez saisir à nouveau vos identifiants pour accéder à votre compte.',
        style: TextStyle(fontSize: 13.5, color: AppColors.slate600),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Annuler', style: TextStyle(color: AppColors.slate500)),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(
            'Se déconnecter',
            style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  // The router redirect sends us back to /connexion as soon as the session
  // clears, so there is no navigation to do here.
  if (confirmed == true) await auth.logout();
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });

  final IconData icon;
  final String label;

  /// Second line, for a row whose state is worth showing at a glance —
  /// which account is currently active, say.
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.rose600 : AppColors.slate600;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color, size: 20),
      title: Text(label, style: TextStyle(color: danger ? AppColors.rose600 : AppColors.slate900, fontWeight: FontWeight.w600, fontSize: 13.5)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
      trailing: danger ? null : const Icon(Icons.chevron_right, color: AppColors.slate300),
    );
  }
}
