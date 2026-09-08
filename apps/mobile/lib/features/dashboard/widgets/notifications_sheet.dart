import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/invoice.dart';
import '../../../data/models/transaction.dart';
import '../../../state/app_state.dart';

/// What the bell has to say.
///
/// There is no push-notification service behind this app, and the bell used
/// to answer "Aucune nouvelle notification" unconditionally — a control that
/// says the same thing whatever is happening. Everything here is derived
/// from data the app already holds, so it is at least true: bills past their
/// deadline, bills due within the week, a jar that reached its goal, and
/// anything that moved today.
///
/// A real push service replaces the source, not the screen.

class AppNotification {
  const AppNotification({
    required this.icon,
    required this.colorKey,
    required this.title,
    required this.body,
    required this.urgent,
    this.route,
  });

  final IconData icon;
  final String colorKey;
  final String title;
  final String body;
  final bool urgent;
  final String? route;
}

List<AppNotification> buildNotifications(AppState app) {
  final items = <AppNotification>[];

  final overdue = app.invoices.where((i) => i.overdue && !i.isReceivable).toList();
  for (final invoice in overdue) {
    items.add(AppNotification(
      icon: Icons.warning_amber_rounded,
      colorKey: 'rose',
      title: invoice.label,
      body: '${Formatters.dueLabel(invoice.dueOn)} · ${Formatters.cfa(invoice.amount)}',
      urgent: true,
      route: '/factures',
    ));
  }

  final soon = app.invoices.where((i) {
    if (i.status != InvoiceStatus.due || i.overdue || i.isReceivable) return false;
    final days = i.daysUntilDue;
    return days != null && days <= 7;
  });
  for (final invoice in soon) {
    items.add(AppNotification(
      icon: Icons.event_outlined,
      colorKey: 'amber',
      title: invoice.label,
      body: '${Formatters.dueLabel(invoice.dueOn)} · ${Formatters.cfa(invoice.amount)}',
      urgent: false,
      route: '/factures',
    ));
  }

  for (final jar in app.jars.where((j) => j.goalReached)) {
    items.add(AppNotification(
      icon: Icons.savings_outlined,
      colorKey: 'emerald',
      title: 'Objectif atteint : ${jar.label}',
      body: 'Vous avez mis de côté ${Formatters.cfa(jar.balance)}.',
      urgent: false,
      route: '/caisses',
    ));
  }

  final today = DateTime.now();
  final movedToday = app.transactions.where((t) {
    if (t.kind == TransactionKind.move || t.kind == TransactionKind.fee) return false;
    return t.timestamp.year == today.year &&
        t.timestamp.month == today.month &&
        t.timestamp.day == today.day;
  }).take(5);
  for (final tx in movedToday) {
    items.add(AppNotification(
      icon: tx.amount > 0 ? Icons.call_received : Icons.call_made,
      colorKey: tx.amount > 0 ? 'emerald' : 'sky',
      title: tx.label,
      body: '${Formatters.relative(tx.timestamp)} · '
          '${tx.isZeroValue ? 'Réglée hors easyExchange' : Formatters.signed(tx.amount)}',
      urgent: false,
      route: '/portefeuille',
    ));
  }

  return items;
}

/// What the badge on the bell counts: only things that want acting on.
int notificationCount(AppState app) => buildNotifications(app).where((n) => n.urgent).length;

Future<void> showNotificationsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => const _NotificationsSheet(),
  );
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = buildNotifications(app);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Notifications',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.slate400),
                  ),
                ],
              ),
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 40),
                child: Column(
                  children: [
                    Icon(Icons.notifications_none_rounded, size: 32, color: AppColors.slate300),
                    SizedBox(height: 10),
                    Text('Rien à signaler',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    SizedBox(height: 4),
                    Text('Aucune facture en retard, aucun mouvement aujourd’hui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.slate500, fontSize: 12.5)),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final (bg, fg) = AppColors.tile(item.colorKey);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
                        child: Icon(item.icon, size: 18, color: fg),
                      ),
                      title: Text(item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: item.urgent ? FontWeight.w700 : FontWeight.w600,
                          )),
                      subtitle: Text(item.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                      trailing: item.route == null
                          ? null
                          : const Icon(Icons.chevron_right, color: AppColors.slate300),
                      onTap: item.route == null
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              context.push(item.route!);
                            },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
