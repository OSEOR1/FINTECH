import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/confirm_pin_sheet.dart';
import '../../core/widgets/icon_tile.dart';
import '../../state/app_state.dart';

class _Method {
  const _Method(this.name, this.code, this.colorKey);
  final String name;
  final String code;
  final String colorKey;
}

const _methods = [
  _Method('Flooz Moov', 'FLOOZ', 'amber'),
  _Method('T-Money', 'T-MNY', 'sky'),
  _Method('Wave', 'WAVE', 'emerald'),
  _Method('Carte bancaire', 'CARD', 'indigo'),
];

const _quickAmounts = [5000, 10000, 25000, 50000, 100000];

class RechargePage extends StatefulWidget {
  const RechargePage({super.key, this.presetMethod});

  final String? presetMethod;

  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  late String _method;
  final _amountCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _method = _methods
        .firstWhere(
          (m) => widget.presetMethod != null && widget.presetMethod!.contains(m.name),
          orElse: () => _methods.first,
        )
        .name;
  }

  num get _amount => num.tryParse(_amountCtrl.text) ?? 0;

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
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.6,
            children: _methods.map((m) {
              final selected = _method == m.name;
              return InkWell(
                onTap: () => setState(() => _method = m.name),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.brand50 : Colors.white,
                    border: Border.all(color: selected ? AppColors.brand400 : AppColors.slate200),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      CodeTile(code: m.code, colorKey: m.colorKey, size: 34),
                      const SizedBox(width: 8),
                      Expanded(child: Text(m.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                      if (selected) const Icon(Icons.check_circle, color: AppColors.brand600, size: 16),
                    ],
                  ),
                ),
              );
            }).toList(),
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
              if (_amount == 0) {
                setState(() => _error = 'Entrez un montant valide.');
                return;
              }
              showConfirmPinSheet(
                context,
                title: 'Recharge via $_method',
                summaryLabel: 'Montant à créditer',
                amount: _amount,
                confirmLabel: 'Confirmer la recharge',
                onConfirm: () async {
                  final res = await appState.recharge(method: _method, amount: _amount);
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
