import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../core/widgets/payment_method_picker.dart';
import '../../state/app_state.dart';

/// Payout rails only. Crypto and card are deliberately absent: you can fund
/// an account with a card, but a refund to one isn't a withdrawal, and there
/// is no custody wallet to send crypto out of. Wallet is meaningless here —
/// the balance is the *source*, not the destination.
const _withdrawCategories = [
  PaymentCategory.mobileMoney,
  PaymentCategory.paypal,
];

class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  PaymentSelection? _destination;
  final _amountCtrl = TextEditingController();
  String? _error;

  num get _amount => num.tryParse(_amountCtrl.text) ?? 0;

  Future<void> _pickDestination() async {
    final picked = await showPaymentMethodPicker(
      context,
      amount: _amount,
      title: 'Où envoyer vos fonds ?',
      categories: _withdrawCategories,
    );
    if (picked == null) return;
    setState(() {
      _destination = picked;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final state = context.watch<AppState>();
    // The account in focus, not the user's grand total — you cannot withdraw
    // from a pocket you are not looking at.
    final balance = state.spendableBalance;
    // Served, never hardcoded: the client used to hold its own copy of this
    // number and would quote the old fee while the server charged the new one.
    final fee = state.config.withdrawalFee;

    return Scaffold(
      appBar: AppBar(title: const Text('Retirer des fonds')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const Text('DESTINATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickDestination,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _destination == null ? AppColors.slate200 : AppColors.brand400),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: AppColors.brand50, borderRadius: BorderRadius.circular(11)),
                    alignment: Alignment.center,
                    child: Icon(
                      _destination == null
                          ? Icons.south_east_rounded
                          : paymentCategoryMeta[_destination!.category]!.icon,
                      color: AppColors.brand600,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _destination == null
                        ? const Text('Choisir une destination…',
                            style: TextStyle(color: AppColors.slate400, fontSize: 13.5))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(paymentCategoryMeta[_destination!.category]!.label,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                              Text(_destination!.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                            ],
                          ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.slate400, size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('MONTANT (FCFA)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
          const SizedBox(height: 8),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(hintText: '20 000', errorText: _error),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 6),
          Text('Solde disponible : ${Formatters.cfa(balance)}', style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: AppColors.amber50, borderRadius: BorderRadius.circular(14)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Frais de retrait', style: TextStyle(color: AppColors.amber700, fontSize: 13)),
                Text(Formatters.cfa(fee), style: const TextStyle(color: AppColors.amber700, fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.file_download_outlined, size: 18),
            label: const Text('Retirer'),
            onPressed: () {
              if (_destination == null) {
                setState(() => _error = 'Choisissez une destination.');
                return;
              }
              if (_amount == 0) {
                setState(() => _error = 'Entrez un montant valide.');
                return;
              }
              if (_amount + fee > balance) {
                setState(() => _error = 'Solde insuffisant pour ce retrait.');
                return;
              }
              final destination = _destination!.label;
              showConfirmPinSheet(
                context,
                title: 'Retrait vers $destination',
                summaryLabel: 'Montant à retirer',
                amount: _amount,
                confirmLabel: 'Confirmer le retrait',
                onConfirm: (pin) async {
                  final res = await appState.withdraw(method: destination, amount: _amount, pin: pin);
                  _amountCtrl.clear();
                  return (ref: res.ref);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
