import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../core/widgets/payment_method_picker.dart';
import '../../state/app_state.dart';

/// Recharging draws on an *external* source, so the wallet category (paying
/// from the easyExchange balance) is deliberately excluded — same reasoning
/// as the web app's Recharge screen.
const _rechargeCategories = [
  PaymentCategory.mobileMoney,
  PaymentCategory.card,
  PaymentCategory.paypal,
  PaymentCategory.crypto,
];

const _quickAmounts = [5000, 10000, 25000, 50000, 100000];

class RechargePage extends StatefulWidget {
  const RechargePage({super.key, this.presetMethod});

  final String? presetMethod;

  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  PaymentSelection? _method;
  final _amountCtrl = TextEditingController();
  String? _error;

  /// Dashboard shortcuts deep-link here with ?method=Flooz etc. Pre-select
  /// the matching operator so the tile the user tapped is already chosen.
  @override
  void initState() {
    super.initState();
    final preset = widget.presetMethod;
    if (preset == null) return;
    final match = mobileMoneyOperators.where(
      (o) => o.name.toLowerCase().contains(preset.toLowerCase()) ||
          preset.toLowerCase().contains(o.name.split(' ').first.toLowerCase()),
    );
    if (match.isNotEmpty) {
      final o = match.first;
      _method = PaymentSelection(
        category: PaymentCategory.mobileMoney,
        label: '${o.name} (${o.dialCode})',
      );
    }
  }

  num get _amount => num.tryParse(_amountCtrl.text) ?? 0;

  Future<void> _pickMethod() async {
    final picked = await showPaymentMethodPicker(
      context,
      amount: _amount,
      title: 'Recharger votre compte',
      categories: _rechargeCategories,
    );
    if (picked == null) return;
    setState(() {
      _method = picked;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Recharge')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const Text('MÉTHODE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
          const SizedBox(height: 10),
          InkWell(
            onTap: _pickMethod,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _method == null ? AppColors.slate200 : AppColors.brand400),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.brand50,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _method == null
                          ? Icons.add_card_outlined
                          : paymentCategoryMeta[_method!.category]!.icon,
                      color: AppColors.brand600,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _method == null
                        ? const Text('Choisir un moyen de paiement…',
                            style: TextStyle(color: AppColors.slate400, fontSize: 13.5))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(paymentCategoryMeta[_method!.category]!.label,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                              Text(_method!.label,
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
          const SizedBox(height: 18),
          const Text('MONTANT (FCFA)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
          const SizedBox(height: 8),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(hintText: '10 000', errorText: _error),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickAmounts.map((a) {
              return ActionChip(
                label: Text(Formatters.cfa(a), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate600)),
                backgroundColor: AppColors.slate100,
                side: BorderSide.none,
                onPressed: () => setState(() {
                  _amountCtrl.text = a.toString();
                  _error = null;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            icon: const Icon(Icons.credit_card, size: 18),
            label: const Text('Recharger'),
            onPressed: () {
              if (_method == null) {
                setState(() => _error = 'Choisissez un moyen de paiement.');
                return;
              }
              if (_amount == 0) {
                setState(() => _error = 'Entrez un montant valide.');
                return;
              }
              final method = _method!.label;
              showConfirmPinSheet(
                context,
                title: 'Recharge via $method',
                summaryLabel: 'Montant à créditer',
                amount: _amount,
                confirmLabel: 'Confirmer la recharge',
                onConfirm: (pin) async {
                  final res = await appState.recharge(method: method, amount: _amount, pin: pin);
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
