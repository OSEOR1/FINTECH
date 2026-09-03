import 'package:flutter/material.dart';

import '../format/formatters.dart';
import '../theme/app_colors.dart';

/// A method the user can pick to pay a bill.
///
/// The wallet balance is the special first row: it debits the internal
/// balance and must match [walletMethodLabel] byte-for-byte so the API
/// recognises it.
class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.colorKey,
    this.isWallet = false,
  });

  final String id;
  final String label;
  final String subtitle;
  final IconData icon;
  final String colorKey;

  /// Marks the wallet-balance row so the picker can highlight it and warn
  /// when the balance is too low.
  final bool isWallet;
}

/// Server sentinel — mirrors WalletService.WALLET_BALANCE_METHOD.
const String walletMethodLabel = 'Solde easyExchange';

/// The methods offered on every pay screen. Static list on purpose: the
/// backend doesn't expose a "methods" endpoint, and the UI catalogue on the
/// web app is a client-side constant too.
List<PaymentMethod> defaultPaymentMethods() => const [
      PaymentMethod(
        id: 'wallet',
        label: walletMethodLabel,
        subtitle: 'Débité directement de votre portefeuille',
        icon: Icons.account_balance_wallet_outlined,
        colorKey: 'brand',
        isWallet: true,
      ),
      PaymentMethod(
        id: 'flooz',
        label: 'Flooz Moov',
        subtitle: 'Confirmez avec votre code sur Moov Money',
        icon: Icons.sim_card_outlined,
        colorKey: 'amber',
      ),
      PaymentMethod(
        id: 'tmoney',
        label: 'T-Money',
        subtitle: 'Confirmez avec votre code sur Togocom',
        icon: Icons.sim_card_outlined,
        colorKey: 'sky',
      ),
      PaymentMethod(
        id: 'wave',
        label: 'Wave',
        subtitle: 'Application Wave — QR ou notification',
        icon: Icons.waves_outlined,
        colorKey: 'emerald',
      ),
      PaymentMethod(
        id: 'card',
        label: 'Carte bancaire',
        subtitle: 'Visa ou Mastercard 3DS',
        icon: Icons.credit_card_outlined,
        colorKey: 'indigo',
      ),
    ];

/// Opens a modal bottom sheet listing the available methods and returns
/// whichever the user picks, or null if they dismiss the sheet.
///
/// [amount] and [walletBalance] are used to disable (and label) the wallet
/// row when the balance can't cover the bill — the API would refuse anyway
/// and this reads more clearly than a generic "Solde insuffisant" toast.
Future<PaymentMethod?> showPaymentMethodPicker(
  BuildContext context, {
  required num amount,
  required num walletBalance,
  String title = 'Choisir un moyen de paiement',
  List<PaymentMethod>? methods,
}) {
  return showModalBottomSheet<PaymentMethod>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _PaymentMethodSheet(
      title: title,
      amount: amount,
      walletBalance: walletBalance,
      methods: methods ?? defaultPaymentMethods(),
    ),
  );
}

class _PaymentMethodSheet extends StatelessWidget {
  const _PaymentMethodSheet({
    required this.title,
    required this.amount,
    required this.walletBalance,
    required this.methods,
  });

  final String title;
  final num amount;
  final num walletBalance;
  final List<PaymentMethod> methods;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.slate400),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Montant à régler',
                    style: TextStyle(color: AppColors.slate500, fontSize: 12.5)),
                Text(Formatters.cfa(amount),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...methods.map((method) {
            final disabled = method.isWallet && walletBalance < amount;
            return _MethodTile(
              method: method,
              disabled: disabled,
              disabledLabel: disabled ? 'Solde insuffisant' : null,
              onTap: disabled ? null : () => Navigator.of(context).pop(method),
            );
          }),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.disabled,
    required this.disabledLabel,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool disabled;
  final String? disabledLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.tile(method.colorKey);
    final subtitle = disabledLabel ?? method.subtitle;
    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: Icon(method.icon, color: fg, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        method.isWallet ? 'Solde easyExchange' : method.label,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: disabled ? AppColors.rose600 : AppColors.slate500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!disabled)
                  const Icon(Icons.chevron_right_rounded, color: AppColors.slate400, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
