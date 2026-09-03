import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/fade_in.dart';
import '../../../state/app_state.dart';

class HomeBalanceHeader extends StatefulWidget {
  const HomeBalanceHeader({super.key, required this.onNotifications});

  final VoidCallback onNotifications;

  @override
  State<HomeBalanceHeader> createState() => _HomeBalanceHeaderState();
}

class _HomeBalanceHeaderState extends State<HomeBalanceHeader> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user!;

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
                    onTap: widget.onNotifications,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration:
                          BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
                      child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Container(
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'SOLDE DISPONIBLE',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4),
                        ),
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
                        _hidden ? '••• •••' : Formatters.amount(user.balance),
                        // Keyed on the text so a new balance (or toggling
                        // visibility) cross-fades instead of snapping.
                        key: ValueKey(_hidden ? 'hidden' : user.balance),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Text('FCFA',
                        style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _MiniStatsRow(),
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
    final received = transactions.where((t) => t.amount > 0).fold<num>(0, (s, t) => s + t.amount);
    final sent = transactions.where((t) => t.amount < 0).fold<num>(0, (s, t) => s + t.amount.abs());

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
