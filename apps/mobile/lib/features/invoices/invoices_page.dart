import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/text/initials.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/payment_method_picker.dart';
import '../../data/models/invoice.dart';
import '../../state/app_state.dart';
import 'create_invoice_sheet.dart';

class InvoicesPage extends StatefulWidget {
  const InvoicesPage({super.key, this.presetProvider, this.presetCategory});

  /// Deep-linked from the Paiements shortcuts: opens the new-invoice sheet
  /// with the biller already filled in, so tapping "CEET — Électricité"
  /// does something CEET-specific instead of just landing on the list.
  final String? presetProvider;
  final String? presetCategory;

  @override
  State<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends State<InvoicesPage> {
  @override
  void initState() {
    super.initState();
    if (widget.presetProvider == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showCreateInvoiceSheet(
        context,
        presetProvider: widget.presetProvider,
        presetCategory: widget.presetCategory,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final payable = appState.invoices.where((i) => !i.isReceivable).toList();
    final due = payable.where((i) => i.status == InvoiceStatus.due).toList();
    final paid = payable.where((i) => i.status == InvoiceStatus.paid).toList();
    final receivable = appState.invoices.where((i) => i.isReceivable).toList();

    // Overdue bills float to the top of the outstanding list: the deadline
    // is the only thing that makes one bill more urgent than another.
    due.sort((a, b) {
      if (a.overdue != b.overdue) return a.overdue ? -1 : 1;
      final da = a.dueOn, db = b.dueOn;
      if (da == null) return db == null ? 0 : 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });

    final overdueCount = due.where((i) => i.overdue).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Factures'),
        actions: [
          IconButton(
            tooltip: 'Nouvelle facture',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showCreateInvoiceSheet(context),
          ),
        ],
      ),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: appState.refresh,
        color: AppColors.brand600,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            if (overdueCount > 0) ...[
              _OverdueBanner(count: overdueCount),
              const SizedBox(height: 14),
            ],
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bolt, color: AppColors.amber600, size: 18),
                      const SizedBox(width: 6),
                      Text('Factures à régler (${due.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (due.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Aucune facture en attente. Vous êtes à jour !',
                          style: TextStyle(color: AppColors.slate400, fontSize: 13)),
                    ),
                  for (final inv in due) _DueInvoiceCard(invoice: inv, appState: appState),
                ],
              ),
            ),
            if (receivable.isNotEmpty) ...[
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.north_east_rounded, color: AppColors.emerald600, size: 17),
                        const SizedBox(width: 6),
                        Text('À encaisser (${receivable.length})',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final inv in receivable) _ReceivableRow(invoice: inv),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Historique des factures payées',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  if (paid.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Aucune facture payée pour le moment.',
                          style: TextStyle(color: AppColors.slate400, fontSize: 13)),
                    ),
                  for (final (i, inv) in paid.indexed) ...[
                    _PaidInvoiceRow(invoice: inv),
                    if (i < paid.length - 1) const Divider(height: 1),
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

class _OverdueBanner extends StatelessWidget {
  const _OverdueBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.rose50, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.rose600, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              count == 1
                  ? 'Une facture a dépassé son échéance.'
                  : '$count factures ont dépassé leur échéance.',
              style: const TextStyle(color: AppColors.rose600, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _DueInvoiceCard extends StatelessWidget {
  const _DueInvoiceCard({required this.invoice, required this.appState});

  final Invoice invoice;
  final AppState appState;

  Future<void> _pay(BuildContext context) async {
    // Two-step confirmation: pick the method, then the PIN for the actual
    // debit — matching how the web app works.
    final method = await showPaymentMethodPicker(
      context,
      amount: invoice.amount,
      walletBalance: appState.spendableBalance,
      jars: appState.jars,
      title: invoice.label,
    );
    if (method == null || !context.mounted) return;
    showConfirmPinSheet(
      context,
      title: invoice.label,
      summaryLabel: method.isInternal ? 'Montant de la facture' : 'À régler via ${method.label}',
      amount: invoice.amount,
      confirmLabel: method.isInternal ? 'Payer la facture' : 'Marquer comme payée',
      // Nothing of ours moves when the bill was settled elsewhere, so there
      // is nothing for a PIN to authorise.
      requiresPin: method.isInternal,
      onConfirm: (pin) async {
        final res = await appState.payInvoice(
          invoice.id,
          method: method.isWallet ? null : method.label,
          pin: method.isInternal ? pin : null,
        );
        return res == null ? null : (ref: res.ref);
      },
    );
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Supprimer cette facture ?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Text('« ${invoice.label} » sera retirée de votre liste.',
            style: const TextStyle(fontSize: 13.5, color: AppColors.slate600)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler', style: TextStyle(color: AppColors.slate500)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer',
                style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) await appState.deleteInvoice(invoice.id);
  }

  @override
  Widget build(BuildContext context) {
    final overdue = invoice.overdue;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: overdue ? AppColors.rose50 : null,
        border: Border.all(color: overdue ? AppColors.rose200 : AppColors.slate200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CodeTile(code: initialsOf(invoice.provider), colorKey: invoice.colorKey, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(invoice.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    if (invoice.isRecurring) ...[
                      const SizedBox(width: 5),
                      const Icon(Icons.autorenew_rounded, size: 13, color: AppColors.slate400),
                    ],
                  ],
                ),
                Text(
                  Formatters.dueLabel(invoice.dueOn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: overdue ? AppColors.rose600 : AppColors.slate400,
                    fontSize: 11,
                    fontWeight: overdue ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                Text(Formatters.cfa(invoice.amount),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.slate400),
            tooltip: 'Options',
            onSelected: (value) {
              if (value == 'edit') showCreateInvoiceSheet(context, existing: invoice);
              if (value == 'delete') _delete(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Modifier')),
              PopupMenuItem(value: 'delete', child: Text('Supprimer')),
            ],
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
            onPressed: () => _pay(context),
            child: const Text('Payer', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}

class _PaidInvoiceRow extends StatelessWidget {
  const _PaidInvoiceRow({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CodeTile(code: initialsOf(invoice.provider), colorKey: invoice.colorKey, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text(
                  // What actually happened, and when — an invoice used to go
                  // silent about both the moment it was settled.
                  [
                    if (invoice.paidAt != null) Formatters.relative(invoice.paidAt!),
                    if (invoice.paidMethod != null) invoice.paidMethod!,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.slate400, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Slate, not emerald: a settled bill is money leaving. Green is
              // the colour this app uses for money coming in.
              Text(Formatters.cfa(invoice.amount),
                  style: const TextStyle(
                      color: AppColors.slate900, fontWeight: FontWeight.w700, fontSize: 13)),
              if (invoice.settledExternally)
                const Text('Hors easyExchange',
                    style: TextStyle(color: AppColors.slate400, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceivableRow extends StatelessWidget {
  const _ReceivableRow({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final paid = invoice.status == InvoiceStatus.paid;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CodeTile(code: initialsOf(invoice.provider), colorKey: invoice.colorKey, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text(
                  paid ? 'Encaissée' : Formatters.dueLabel(invoice.dueOn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: invoice.overdue ? AppColors.rose600 : AppColors.slate400,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('+${Formatters.cfa(invoice.amount)}',
              style: const TextStyle(
                  color: AppColors.emerald600, fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      ),
    );
  }
}
