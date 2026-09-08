import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/account.dart';
import '../../data/models/payment_method.dart';
import '../format/formatters.dart';
import '../theme/app_colors.dart';

// Re-exported so callers get the catalogue and the picker from one import.
export '../../data/models/payment_method.dart'
    show
        PaymentCategory,
        PaymentSelection,
        paymentCategoryMeta,
        mobileMoneyOperators,
        cryptoCurrencies,
        walletMethodLabel,
        jarMethodLabel;

/// Opens the payment-method sheet and returns what the user settled on, or
/// null if they dismissed it.
///
/// [categories] lets each caller drop the ones that make no sense for it —
/// Recharge and Retrait draw on an outside source, so they omit
/// [PaymentCategory.wallet]. [walletBalance] is only consulted when the
/// wallet category is offered, to grey it out when it can't cover [amount].
///
/// [jars] are the user's caisses. The jar category is dropped automatically
/// when the list is empty, so a caller can always offer it without first
/// checking whether this particular user has any.
Future<PaymentSelection?> showPaymentMethodPicker(
  BuildContext context, {
  required num amount,
  num walletBalance = 0,
  String title = 'Choisir un moyen de paiement',
  List<PaymentCategory> categories = PaymentCategory.values,
  List<Account> jars = const [],
}) {
  final available = categories
      .where((c) => c != PaymentCategory.jar || jars.isNotEmpty)
      .toList();
  return showModalBottomSheet<PaymentSelection>(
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
      categories: available,
      jars: jars,
    ),
  );
}

class _PaymentMethodSheet extends StatefulWidget {
  const _PaymentMethodSheet({
    required this.title,
    required this.amount,
    required this.walletBalance,
    required this.categories,
    required this.jars,
  });

  final String title;
  final num amount;
  final num walletBalance;
  final List<PaymentCategory> categories;
  final List<Account> jars;

  @override
  State<_PaymentMethodSheet> createState() => _PaymentMethodSheetState();
}

class _PaymentMethodSheetState extends State<_PaymentMethodSheet> {
  late PaymentCategory _category = widget.categories.first;

  MobileMoneyOperator? _operator;
  final _phone = TextEditingController();
  bool _phoneConfirmed = false;

  final _paypalEmail = TextEditingController();
  CryptoCurrency _crypto = cryptoCurrencies.first;

  /// Defaults to the jar most able to cover the amount, so the common case
  /// needs no second tap.
  late Account? _jar = _bestJar();

  String? _error;

  Account? _bestJar() {
    if (widget.jars.isEmpty) return null;
    final affordable = widget.jars.where((j) => j.balance >= widget.amount).toList();
    if (affordable.isEmpty) return widget.jars.first;
    // Spend from the tightest jar that still covers it, leaving the fuller
    // ones intact — the same instinct as reaching for the smallest note.
    affordable.sort((a, b) => a.balance.compareTo(b.balance));
    return affordable.first;
  }

  bool get _walletTooLow =>
      widget.categories.contains(PaymentCategory.wallet) && widget.walletBalance < widget.amount;

  bool get _jarTooLow => _jar != null && _jar!.balance < widget.amount;

  @override
  void dispose() {
    _phone.dispose();
    _paypalEmail.dispose();
    super.dispose();
  }

  /// Mirrors the web's `usePaymentMethod.methodLabel()` exactly — the label
  /// is what the backend stores and shows in the transaction history, so
  /// the two clients must produce identical strings.
  String _methodLabel() {
    switch (_category) {
      case PaymentCategory.wallet:
        return walletMethodLabel;
      case PaymentCategory.jar:
        return jarMethodLabel(_jar!.label);
      case PaymentCategory.mobileMoney:
        return '${_operator!.name} (${_phone.text.trim()})';
      case PaymentCategory.card:
        return 'Carte bancaire';
      case PaymentCategory.paypal:
        return 'PayPal (${_paypalEmail.text.trim()})';
      case PaymentCategory.crypto:
        return 'Crypto — ${_crypto.label}';
    }
  }

  bool _validate() {
    if (_category == PaymentCategory.wallet && _walletTooLow) {
      setState(() => _error = 'Solde insuffisant pour régler ce montant.');
      return false;
    }
    if (_category == PaymentCategory.jar) {
      if (_jar == null) {
        setState(() => _error = 'Choisissez une caisse.');
        return false;
      }
      if (_jarTooLow) {
        setState(() => _error = 'La caisse « ${_jar!.label} » ne couvre pas ce montant.');
        return false;
      }
    }
    if (_category == PaymentCategory.mobileMoney) {
      if (_operator == null) {
        setState(() => _error = 'Choisissez votre opérateur mobile money.');
        return false;
      }
      if (!_phoneConfirmed) {
        setState(() => _error = 'Confirmez votre numéro de téléphone avant de continuer.');
        return false;
      }
    }
    if (_category == PaymentCategory.paypal &&
        !RegExp(r'^\S+@\S+\.\S+$').hasMatch(_paypalEmail.text.trim())) {
      setState(() => _error = 'Entrez une adresse email PayPal valide.');
      return false;
    }
    setState(() => _error = null);
    return true;
  }

  void _confirmPhone() {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) {
      setState(() => _error = 'Entrez un numéro de téléphone valide.');
      return;
    }
    setState(() {
      _error = null;
      _phoneConfirmed = true;
    });
  }

  Future<void> _pickOperator() async {
    final picked = await showModalBottomSheet<MobileMoneyOperator>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const _OperatorPickerSheet(),
    );
    if (picked == null) return;
    setState(() {
      _operator = picked;
      _phone.text = '${picked.dialCode} ';
      _phoneConfirmed = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Cap at 88% so the sheet never fully hides the page behind it, and let
    // it shrink for the short categories (card has no fields at all).
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.slate400),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration:
                        BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: Text('Montant à régler',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppColors.slate500, fontSize: 12.5)),
                        ),
                        const SizedBox(width: 12),
                        Text(Formatters.cfa(widget.amount),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const _SectionLabel('Méthode'),
                  const SizedBox(height: 8),
                  _CategoryGrid(
                    categories: widget.categories,
                    selected: _category,
                    walletDisabled: _walletTooLow,
                    onSelect: (c) => setState(() {
                      _category = c;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  _fieldsForCategory(),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _ErrorLine(message: _error!),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (!_validate()) return;
                    Navigator.of(context).pop(
                      PaymentSelection(
                        category: _category,
                        label: _methodLabel(),
                        jarId: _category == PaymentCategory.jar ? _jar?.id : null,
                      ),
                    );
                  },
                  child: const Text('Continuer'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldsForCategory() {
    switch (_category) {
      case PaymentCategory.wallet:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _walletTooLow ? AppColors.rose50 : AppColors.slate50,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(_walletTooLow ? 'Solde insuffisant' : 'Solde disponible',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: _walletTooLow ? AppColors.rose600 : AppColors.slate500, fontSize: 12.5)),
              ),
              const SizedBox(width: 12),
              Text(Formatters.cfa(widget.walletBalance),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _walletTooLow ? AppColors.rose600 : AppColors.slate900,
                  )),
            ],
          ),
        );

      case PaymentCategory.jar:
        return _JarChooser(
          jars: widget.jars,
          selected: _jar,
          amount: widget.amount,
          onSelect: (j) => setState(() {
            _jar = j;
            _error = null;
          }),
        );

      case PaymentCategory.mobileMoney:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionLabel('Opérateur'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickOperator,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.slate200),
                  ),
                  child: Row(
                    children: [
                      if (_operator != null) ...[
                        Text(_operator!.flag, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_operator!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                              Text('${_operator!.country} · ${_operator!.dialCode}',
                                  style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                            ],
                          ),
                        ),
                      ] else
                        const Expanded(
                          child: Text('Choisir un opérateur…',
                              style: TextStyle(color: AppColors.slate400, fontSize: 13.5)),
                        ),
                      const Icon(Icons.expand_more_rounded, color: AppColors.slate400, size: 20),
                    ],
                  ),
                ),
              ),
              if (_operator != null) ...[
                const SizedBox(height: 14),
                const _SectionLabel('Numéro de téléphone'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(hintText: '+228 90 00 00 00'),
                        onChanged: (_) => setState(() {
                          _phoneConfirmed = false;
                          _error = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Confirming is a deliberate second step: the number is
                    // what the operator would actually debit, and there's no
                    // way to undo a wrong one after the fact.
                    SizedBox(
                      height: 48,
                      child: _phoneConfirmed
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: AppColors.emerald50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.check_circle_rounded, color: AppColors.emerald600, size: 18),
                                  SizedBox(width: 6),
                                  Text('Confirmé',
                                      style: TextStyle(
                                          color: AppColors.emerald600,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5)),
                                ],
                              ),
                            )
                          : OutlinedButton(
                              onPressed: _confirmPhone,
                              child: const Text('Confirmer', style: TextStyle(fontSize: 12.5)),
                            ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );

      case PaymentCategory.card:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
          child: const Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.slate500),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Vous serez redirigé vers la page sécurisée 3-D Secure de votre banque pour saisir votre carte.',
                  style: TextStyle(color: AppColors.slate500, fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        );

      case PaymentCategory.paypal:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionLabel('Email du compte PayPal'),
              const SizedBox(height: 8),
              TextField(
                controller: _paypalEmail,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'vous@exemple.com'),
                onChanged: (_) => setState(() => _error = null),
              ),
            ],
          ),
        );

      case PaymentCategory.crypto:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionLabel('Actif'),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final c in cryptoCurrencies) ...[
                    Expanded(child: _CryptoTile(
                      crypto: c,
                      selected: _crypto.id == c.id,
                      onTap: () => setState(() => _crypto = c),
                    )),
                    if (c != cryptoCurrencies.last) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _SectionLabel('Adresse de dépôt ${_crypto.label}'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.slate200),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        _crypto.address,
                        maxLines: 2,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copier',
                      icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.slate500),
                      onPressed: () async {
                        // Resolve the messenger before awaiting — the sheet's
                        // context may be gone by the time the clipboard call
                        // returns.
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: _crypto.address));
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Adresse copiée dans le presse-papier.')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    required this.selected,
    required this.walletDisabled,
    required this.onSelect,
  });

  final List<PaymentCategory> categories;
  final PaymentCategory selected;
  final bool walletDisabled;
  final ValueChanged<PaymentCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < categories.length; i += 2) ...[
          // No CrossAxisAlignment.stretch here: this Row sits in a
          // vertically-unbounded ListView, and stretch would demand an
          // infinite height. Both tiles cap their text at one line, so they
          // come out the same height anyway.
          Row(
            children: [
              Expanded(child: _tile(categories[i])),
              const SizedBox(width: 10),
              if (i + 1 < categories.length)
                Expanded(child: _tile(categories[i + 1]))
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
          if (i + 2 < categories.length) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _tile(PaymentCategory id) {
    final meta = paymentCategoryMeta[id]!;
    final isSelected = selected == id;
    final dimmed = id == PaymentCategory.wallet && walletDisabled;
    final (bg, fg) = AppColors.tile(meta.colorKey);

    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelect(id),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.brand50 : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppColors.brand400 : AppColors.slate200,
                width: isSelected ? 1.6 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: Icon(meta.icon, color: fg, size: 17),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meta.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      const SizedBox(height: 1),
                      Text(dimmed ? 'Solde insuffisant' : meta.desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: dimmed ? AppColors.rose600 : AppColors.slate400, fontSize: 10.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CryptoTile extends StatelessWidget {
  const _CryptoTile({required this.crypto, required this.selected, required this.onTap});

  final CryptoCurrency crypto;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.tile(crypto.colorKey);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.brand400 : Colors.transparent,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(crypto.symbol,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
              const SizedBox(height: 4),
              Text(crypto.id,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 10.5, color: AppColors.slate600)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Searchable operator list, grouped by country. 37 entries is too many for
/// a plain dropdown, and people know their operator by name or by country.
class _OperatorPickerSheet extends StatefulWidget {
  const _OperatorPickerSheet();

  @override
  State<_OperatorPickerSheet> createState() => _OperatorPickerSheetState();
}

class _OperatorPickerSheetState extends State<_OperatorPickerSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final matches = q.isEmpty
        ? mobileMoneyOperators
        : mobileMoneyOperators
            .where((o) =>
                o.name.toLowerCase().contains(q) ||
                o.country.toLowerCase().contains(q) ||
                o.dialCode.contains(q))
            .toList();

    // Preserve the source order (already grouped west→north) while
    // inserting a header each time the country changes.
    final rows = <Widget>[];
    String? lastCountry;
    for (final o in matches) {
      if (o.country != lastCountry) {
        rows.add(Padding(
          padding: EdgeInsets.only(top: lastCountry == null ? 0 : 14, bottom: 6, left: 4),
          child: Text('${o.flag}  ${o.country}',
              style: const TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.slate500)),
        ));
        lastCountry = o.country;
      }
      rows.add(_OperatorRow(operator: o, onTap: () => Navigator.of(context).pop(o)));
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Opérateur mobile money',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: AppColors.slate400),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: TextField(
                controller: _search,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Rechercher un opérateur ou un pays…',
                  prefixIcon: Icon(Icons.search_rounded, color: AppColors.slate400, size: 20),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Flexible(
              child: matches.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Text('Aucun opérateur trouvé.',
                          style: TextStyle(color: AppColors.slate400, fontSize: 13)),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: rows,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OperatorRow extends StatelessWidget {
  const _OperatorRow({required this.operator, required this.onTap});

  final MobileMoneyOperator operator;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.tile(operator.colorKey);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Icon(Icons.smartphone_rounded, color: fg, size: 17),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(operator.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
              ),
              Text(operator.dialCode,
                  style: const TextStyle(color: AppColors.slate400, fontSize: 12)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: AppColors.slate300, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.slate500,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.rose600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(message,
              style: const TextStyle(
                  color: AppColors.rose600, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}


/// Lists the user's caisses as fundable sources, each with its own balance
/// and its own "can this cover the amount?" check — the same question the
/// wallet tile answers, asked once per envelope.
class _JarChooser extends StatelessWidget {
  const _JarChooser({
    required this.jars,
    required this.selected,
    required this.amount,
    required this.onSelect,
  });

  final List<Account> jars;
  final Account? selected;
  final num amount;
  final ValueChanged<Account> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final jar in jars) ...[
          _JarTile(
            jar: jar,
            selected: jar.id == selected?.id,
            covers: jar.balance >= amount,
            onTap: () => onSelect(jar),
          ),
          if (jar != jars.last) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _JarTile extends StatelessWidget {
  const _JarTile({
    required this.jar,
    required this.selected,
    required this.covers,
    required this.onTap,
  });

  final Account jar;
  final bool selected;
  final bool covers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = selected
        ? (covers ? AppColors.brand400 : AppColors.rose500)
        : AppColors.slate200;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand50 : Colors.white,
          border: Border.all(color: border, width: selected ? 1.4 : 1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.emerald50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.savings_outlined, size: 17, color: AppColors.emerald600),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jar.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  Text(
                    covers ? Formatters.cfa(jar.balance) : 'Solde insuffisant',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: covers ? FontWeight.w500 : FontWeight.w700,
                      color: covers ? AppColors.slate500 : AppColors.rose600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 18,
              color: selected ? AppColors.brand600 : AppColors.slate300,
            ),
          ],
        ),
      ),
    );
  }
}
