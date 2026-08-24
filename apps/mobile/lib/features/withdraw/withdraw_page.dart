import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../state/app_state.dart';

const _destinations = [
  ('Mobile Money', 'Flooz, T-Money ou Wave'),
  ('Compte bancaire', 'Virement vers votre compte'),
];
const _withdrawalFee = 100;

class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  String _destination = _destinations.first.$1;
  final _amountCtrl = TextEditingController();
  String? _error;

  num get _amount => num.tryParse(_amountCtrl.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final balance = context.watch<AppState>().user?.balance ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Retirer des fonds')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const Text('DESTINATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
          const SizedBox(height: 10),
          for (final d in _destinations)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => setState(() => _destination = d.$1),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _destination == d.$1 ? AppColors.brand50 : Colors.white,
                    border: Border.all(color: _destination == d.$1 ? AppColors.brand400 : AppColors.slate200),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                            Text(d.$2, style: const TextStyle(color: AppColors.slate400, fontSize: 12)),
                          ],
                        ),
                      ),
                      if (_destination == d.$1) const Icon(Icons.check_circle, color: AppColors.brand600, size: 18),
                    ],
                  ),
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
                Text(Formatters.cfa(_withdrawalFee), style: const TextStyle(color: AppColors.amber700, fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.file_download_outlined, size: 18),
            label: const Text('Retirer'),
            onPressed: () {
              if (_amount == 0) {
                setState(() => _error = 'Entrez un montant valide.');
                return;
              }
              if (_amount + _withdrawalFee > balance) {
                setState(() => _error = 'Solde insuffisant pour ce retrait.');
                return;
              }
              showConfirmPinSheet(
                context,
                title: 'Retrait vers $_destination',
                summaryLabel: 'Montant à retirer',
                amount: _amount,
                confirmLabel: 'Confirmer le retrait',
                onConfirm: () async {
                  final res = await appState.withdraw(method: _destination, amount: _amount);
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
