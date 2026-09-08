import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/fade_in.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../data/models/transaction.dart';
import '../../state/app_state.dart';

class TransfersPage extends StatelessWidget {
  const TransfersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final contacts = appState.contacts;
    final history = appState.transactions
        .where((t) => t.kind == TransactionKind.transferOut || t.kind == TransactionKind.transferIn)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Transferts')),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: appState.refresh,
        color: AppColors.brand600,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Envoyer de l'argent",
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(
                    // Served, not hardcoded: this line used to quote 250 in
                    // prose while the server was free to charge anything.
                    'Transfert instantané, frais fixes de '
                    '${Formatters.cfa(appState.config.transferFee)}',
                    style: const TextStyle(color: AppColors.slate500, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/transferts/envoyer'),
                      icon: const Icon(Icons.send_rounded, size: 17),
                      label: const Text('Nouveau transfert'),
                    ),
                  ),
                ],
              ),
            ),
            // Hide the whole "Contacts fréquents" strip when there are none —
            // the backend no longer seeds any, so a fresh account otherwise
            // shows a bare 92px band with just a section header floating.
            if (contacts.isNotEmpty) ...[
              const SizedBox(height: 18),
              const SectionHeader(title: 'Contacts fréquents'),
              const SizedBox(height: 10),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: contacts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final c = contacts[i];
                    return InkWell(
                      onTap: () => context.push('/transferts/envoyer?contactId=${c.id}'),
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 72,
                        child: Column(
                          children: [
                            AppAvatar(initials: c.initials),
                            const SizedBox(height: 6),
                            Text(
                              c.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 18),
            const SectionHeader(title: 'Historique des transferts'),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  if (history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text('Aucun transfert pour le moment.',
                          style: TextStyle(color: AppColors.slate400)),
                    ),
                  for (final (i, tx) in history.indexed) ...[
                    FadeIn.staggered(index: i, child: TransactionTile(tx: tx)),
                    if (i < history.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
