import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../core/widgets/icon_tile.dart';
import '../../core/widgets/payment_method_picker.dart';
import '../../data/models/invoice.dart';
import '../../state/app_state.dart';
import 'create_invoice_sheet.dart';

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final due = appState.invoices.where((i) => i.status == InvoiceStatus.due).toList();
    final paid = appState.invoices.where((i) => i.status == InvoiceStatus.paid).toList();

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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.bolt, color: AppColors.amber600, size: 18),
                    const SizedBox(width: 6),
                    Text('Factures à régler (${due.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 10),
                if (due.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Aucune facture en attente. Vous êtes à jour !', style: TextStyle(color: AppColors.slate400, fontSize: 13)),
                  ),
                for (final inv in due) _DueInvoiceCard(invoice: inv, appState: appState),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Historique des factures payées', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                if (paid.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Aucune facture payée pour le moment.', style: TextStyle(color: AppColors.slate400, fontSize: 13)),
                  ),
                for (final inv in paid) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        CodeTile(code: inv.provider.substring(0, 2).toUpperCase(), colorKey: inv.colorKey, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(inv.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text('Réf. ${inv.ref}', style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                            ],
                          ),
                        ),
                        Text(Formatters.cfa(inv.amount), style: const TextStyle(color: AppColors.emerald600, fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                  ),
                  if (inv != paid.last) const Divider(height: 1),
                ],
              ],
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: AppColors.slate200), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          CodeTile(code: invoice.provider.substring(0, 2).toUpperCase(), colorKey: invoice.colorKey, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('Échéance ${invoice.dueDate}', style: const TextStyle(color: AppColors.slate400, fontSize: 11)),
                Text(Formatters.cfa(invoice.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
            onPressed: () async {
              // Two-step confirmation: pick the method, then re-enter the PIN
              // for the actual debit — matches how the web app now works.
              final method = await showPaymentMethodPicker(
                context,
                amount: invoice.amount,
                walletBalance: appState.user?.balance ?? 0,
                title: invoice.label,
              );
              if (method == null || !context.mounted) return;
              showConfirmPinSheet(
                context,
                title: invoice.label,
                summaryLabel:
                    method.isWallet ? 'Montant de la facture' : 'À régler via ${method.label}',
                amount: invoice.amount,
                confirmLabel: method.isWallet ? 'Payer la facture' : 'Payer via ${method.label}',
                onConfirm: () async {
                  // The wallet-balance method is the API's default when no
                  // "method" body is sent — omit it there for byte-parity.
                  final res = await appState.payInvoice(
                    invoice.id,
                    method: method.isWallet ? null : method.label,
                  );
                  return res == null ? null : (ref: res.ref);
                },
              );
            },
            child: const Text('Payer', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}
