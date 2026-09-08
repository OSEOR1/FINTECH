import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/fade_in.dart';
import '../../../data/models/transaction.dart';
import '../../../state/app_state.dart';
import '../../accounts/account_switcher_sheet.dart';
import 'notifications_sheet.dart';

class HomeBalanceHeader extends StatefulWidget {
  const HomeBalanceHeader({super.key});

  @override
  State<HomeBalanceHeader> createState() => _HomeBalanceHeaderState();
}

class _HomeBalanceHeaderState extends State<HomeBalanceHeader> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.user!;
    final account = app.activeAccount;

    // The balance shown is the one you can spend from right now. The user's
    // grand total across every pocket is a different number, and conflating
    // them would let someone try to send money they've earmarked elsewhere.
    final balance = app.spendableBalance;
    final unreadCount = notificationCount(app);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brand600, AppColors.brand900],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Material icon rather than the 👋 emoji: on Flutter web
                  // (CanvasKit) system emoji fonts aren't bundled and render
                  // as a tofu box. `waving_hand_rounded` ships with Material
                  // Icons, so it works on every platform without extra assets.
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Bonjour\n${user.name}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, height: 1.3),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.waving_hand_rounded, color: Color(0xFFFFC93A), size: 20),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => showNotificationsSheet(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
                          child: const Icon(Icons.notifications_none_rounded,
                              color: Colors.white, size: 20),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              constraints: const BoxConstraints(minWidth: 17),
                              decoration: BoxDecoration(
                                color: AppColors.rose500,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.brand700, width: 1.5),
                              ),
                              child: Text(
                                unreadCount > 9 ? '9+' : '$unreadCount',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Tapping the balance switches account. Worth its own affordance
              // rather than hiding in a menu — it changes what every other
              // number on screen refers to.
              InkWell(
                onTap: () => showAccountSwitcher(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              (account == null || account.isMain
                                      ? 'Solde disponible'
                                      : account.label)
                                  .toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.unfold_more_rounded, color: Colors.white70, size: 15),
                          const Spacer(),
                          InkWell(
                            onTap: () => setState(() => _hidden = !_hidden),
                            child: Icon(
                              _hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: Colors.white70,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SoftSwitcher(
                        child: Text(
                          _hidden ? '••• •••' : Formatters.amount(balance),
                          // Keyed on the text so a new balance (or toggling
                          // visibility) cross-fades instead of snapping.
                          key: ValueKey(_hidden ? 'hidden' : balance),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Row(
                        children: [
                          const Text('FCFA',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                          if (!_hidden && app.hasJars) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '· ${Formatters.cfa(app.jars.fold<num>(0, (s, j) => s + j.balance))} en caisse',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white54, fontSize: 12),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const _MiniStatsRow(),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatsRow extends StatelessWidget {
  const _MiniStatsRow();

  @override
  Widget build(BuildContext context) {
    final transactions = context.watch<AppState>().transactions;
    // Internal moves are the same money changing pocket — counting them here
    // would inflate both totals with spending that never happened.
    final real = transactions.where((t) => t.kind != TransactionKind.move);
    final received = real.where((t) => t.amount > 0).fold<num>(0, (s, t) => s + t.amount);
    final sent = real.where((t) => t.amount < 0).fold<num>(0, (s, t) => s + t.amount.abs());

    return Row(
      children: [
        Expanded(child: _StatBox(label: 'Reçu', value: Formatters.amount(received))),
        const SizedBox(width: 10),
        Expanded(child: _StatBox(label: 'Envoyé', value: Formatters.amount(sent))),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration:
          BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
