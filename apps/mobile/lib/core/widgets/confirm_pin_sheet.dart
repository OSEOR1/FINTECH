import 'package:flutter/material.dart';
import '../format/formatters.dart';
import '../theme/app_colors.dart';
import 'pin_pad.dart';

const _correctPin = '1234';

Future<void> showConfirmPinSheet(
  BuildContext context, {
  required String title,
  required String summaryLabel,
  required num amount,
  String confirmLabel = 'Confirmer',
  required Future<({String ref})?> Function() onConfirm,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _ConfirmPinSheet(
      title: title,
      summaryLabel: summaryLabel,
      amount: amount,
      confirmLabel: confirmLabel,
      onConfirm: onConfirm,
    ),
  );
}

class _ConfirmPinSheet extends StatefulWidget {
  const _ConfirmPinSheet({
    required this.title,
    required this.summaryLabel,
    required this.amount,
    required this.confirmLabel,
    required this.onConfirm,
  });

  final String title;
  final String summaryLabel;
  final num amount;
  final String confirmLabel;
  final Future<({String ref})?> Function() onConfirm;

  @override
  State<_ConfirmPinSheet> createState() => _ConfirmPinSheetState();
}

class _ConfirmPinSheetState extends State<_ConfirmPinSheet> {
  String _pin = '';
  bool _error = false;
  bool _submitting = false;
  String? _ref;

  Future<void> _submit() async {
    if (_pin.length != 4) return;
    if (_pin != _correctPin) {
      setState(() => _error = true);
      return;
    }
    setState(() => _submitting = true);
    final result = await widget.onConfirm();
    if (!mounted) return;
    if (result == null) {
      setState(() => _submitting = false);
      return;
    }
    setState(() {
      _ref = result.ref;
      _submitting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _ref == null ? _buildPinStep() : _buildSuccessStep(),
      ),
    );
  }

  List<Widget> _buildPinStep() {
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: AppColors.slate400),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.summaryLabel, style: const TextStyle(color: AppColors.slate500, fontSize: 13)),
            Text(Formatters.cfa(widget.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const Row(
        children: [
          Icon(Icons.lock_outline, size: 14, color: AppColors.slate500),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Entrez votre code PIN à 4 chiffres (indice : 1234)',
              style: TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Center(
        child: PinPad(
          length: 4,
          value: _pin,
          autoFocus: true,
          error: _error,
          onChanged: (v) => setState(() {
            _pin = v;
            _error = false;
          }),
        ),
      ),
      if (_error)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Code PIN incorrect. Réessayez.', style: TextStyle(color: AppColors.rose600, fontSize: 12)),
        ),
      const SizedBox(height: 18),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: (_pin.length == 4 && !_submitting) ? _submit : null,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(widget.confirmLabel),
        ),
      ),
    ];
  }

  List<Widget> _buildSuccessStep() {
    return [
      Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close, color: AppColors.slate400),
        ),
      ),
      Center(
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: AppColors.emerald50, shape: BoxShape.circle),
              child: const Icon(Icons.check_circle, color: AppColors.emerald600, size: 36),
            ),
            const SizedBox(height: 14),
            const Text('Opération réussie', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Référence : $_ref', style: const TextStyle(color: AppColors.slate500, fontSize: 13)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Terminé'),
              ),
            ),
          ],
        ),
      ),
    ];
  }
}
