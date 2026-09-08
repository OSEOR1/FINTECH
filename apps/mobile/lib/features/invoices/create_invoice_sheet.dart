import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/invoice.dart';
import '../../state/app_state.dart';

/// Modal bottom sheet for logging a bill, or editing one already logged.
///
/// Pass [existing] to edit. The API refuses to change a paid invoice, so the
/// caller only offers this on outstanding ones.
Future<void> showCreateInvoiceSheet(
  BuildContext context, {
  Invoice? existing,
  String? presetProvider,
  String? presetCategory,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _CreateInvoiceSheet(
      existing: existing,
      presetProvider: presetProvider,
      presetCategory: presetCategory,
    ),
  );
}

class _CreateInvoiceSheet extends StatefulWidget {
  const _CreateInvoiceSheet({this.existing, this.presetProvider, this.presetCategory});

  final Invoice? existing;
  final String? presetProvider;
  final String? presetCategory;

  @override
  State<_CreateInvoiceSheet> createState() => _CreateInvoiceSheetState();
}

class _CreateInvoiceSheetState extends State<_CreateInvoiceSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _provider =
      TextEditingController(text: widget.existing?.provider ?? widget.presetProvider ?? '');
  late final _category =
      TextEditingController(text: widget.existing?.category ?? widget.presetCategory ?? '');
  late final _label = TextEditingController(text: widget.existing?.label ?? '');
  late final _amount =
      TextEditingController(text: widget.existing == null ? '' : widget.existing!.amount.toString());

  late DateTime? _dueOn = widget.existing?.dueOn;
  late InvoiceRecurrence _recurrence = widget.existing?.recurrence ?? InvoiceRecurrence.none;
  late InvoiceDirection _direction = widget.existing?.direction ?? InvoiceDirection.payable;

  bool _submitting = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void dispose() {
    _provider.dispose();
    _category.dispose();
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueOn ?? now.add(const Duration(days: 30)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _dueOn = picked);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_dueOn == null) {
      setState(() => _error = "L'échéance est requise.");
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final app = context.read<AppState>();
    final amount = num.parse(_amount.text.replaceAll(' ', '').replaceAll(',', '.'));
    try {
      if (_isEditing) {
        await app.updateInvoice(
          widget.existing!.id,
          provider: _provider.text.trim(),
          category: _category.text.trim(),
          label: _label.text.trim().isEmpty ? null : _label.text.trim(),
          amount: amount,
          dueOn: _dueOn,
          recurrence: _recurrence,
        );
      } else {
        await app.createInvoice(
          provider: _provider.text.trim(),
          category: _category.text.trim(),
          label: _label.text.trim().isEmpty ? null : _label.text.trim(),
          amount: amount,
          dueOn: _dueOn!,
          direction: _direction,
          recurrence: _recurrence,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = _isEditing ? 'Impossible de modifier la facture.' : 'Impossible de créer la facture.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusiness = context.read<AppState>().user?.isBusiness ?? false;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(_isEditing ? 'Modifier la facture' : 'Nouvelle facture',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.slate400),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              // A business can also log what it is owed. Personal accounts
              // never see this — it would only be a confusing extra choice.
              if (isBusiness && !_isEditing) ...[
                const _Label('Type'),
                SegmentedButton<InvoiceDirection>(
                  segments: const [
                    ButtonSegment(
                      value: InvoiceDirection.payable,
                      label: Text('À payer', style: TextStyle(fontSize: 12.5)),
                      icon: Icon(Icons.south_west_rounded, size: 15),
                    ),
                    ButtonSegment(
                      value: InvoiceDirection.receivable,
                      label: Text('À encaisser', style: TextStyle(fontSize: 12.5)),
                      icon: Icon(Icons.north_east_rounded, size: 15),
                    ),
                  ],
                  selected: {_direction},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _direction = v.first),
                ),
                const SizedBox(height: 12),
              ],

              _Label(_direction == InvoiceDirection.receivable ? 'Client' : 'Fournisseur'),
              TextFormField(
                controller: _provider,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: _direction == InvoiceDirection.receivable ? 'Nom du client' : 'CEET, Togocom…',
                ),
                validator: (v) => (v?.trim() ?? '').isEmpty ? 'Le fournisseur est requis.' : null,
              ),
              const SizedBox(height: 12),
              const _Label('Catégorie'),
              TextFormField(
                controller: _category,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Électricité, Internet…'),
                validator: (v) => (v?.trim() ?? '').isEmpty ? 'La catégorie est requise.' : null,
              ),
              const SizedBox(height: 12),
              const _Label('Libellé (facultatif)'),
              TextFormField(
                controller: _label,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Facture CEET — mars 2026'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label('Montant (FCFA)'),
                        TextFormField(
                          controller: _amount,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(hintText: '15 000'),
                          validator: (v) {
                            final raw = (v ?? '').replaceAll(' ', '').replaceAll(',', '.');
                            if (raw.isEmpty) return 'Requis.';
                            final n = num.tryParse(raw);
                            if (n == null || n <= 0) return 'Montant invalide.';
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label('Échéance'),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: const InputDecoration(),
                            child: Text(
                              _dueOn == null ? 'Choisir…' : Formatters.dateMedium(_dueOn!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: _dueOn == null ? AppColors.slate400 : AppColors.slate900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Electricity, water and rent all come back every month. A bill
              // that regenerates itself is the difference between a tracker
              // and a chore.
              const _Label('Récurrence'),
              DropdownButtonFormField<InvoiceRecurrence>(
                initialValue: _recurrence,
                items: InvoiceRecurrence.values
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.label, style: const TextStyle(fontSize: 13.5)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _recurrence = v ?? InvoiceRecurrence.none),
              ),

              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: AppColors.rose50, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.rose600),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                                color: AppColors.rose600, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_isEditing ? 'Enregistrer' : 'Créer la facture'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.slate600),
      ),
    );
  }
}
