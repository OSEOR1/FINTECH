import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';

import '../../core/format/formatters.dart';
import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/pin_pad.dart';
import '../../core/widgets/step_header.dart';
import '../../data/mock/mock_data.dart';
import '../../data/models/contact.dart';
import '../../state/app_state.dart';


/// The SMS step that used to sit between confirmation and success is gone.
/// It compared the typed code against a constant in this file, so it let
/// every transfer through and stopped none — a control that does nothing is
/// worse than no control, because it is mistaken for one. The PIN is now
/// checked server-side, which makes it the real second factor.
const _steps = ['Saisie', 'Confirmation', 'Succès'];

class SendMoneyFlowPage extends StatefulWidget {
  const SendMoneyFlowPage({super.key, this.contactId});

  final String? contactId;

  @override
  State<SendMoneyFlowPage> createState() => _SendMoneyFlowPageState();
}

class _SendMoneyFlowPageState extends State<SendMoneyFlowPage> {
  int _step = 1;

  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _motifCtrl = TextEditingController();

  String? _phoneError;
  String? _nameError;
  String? _amountError;

  String _pin = '';

  /// Message from the API when the transfer is refused — insufficient
  /// balance, daily cap reached, wrong PIN, server unreachable.
  String? _submitError;
  bool _submitting = false;

  ({String ref, num total, Contact recipient})? _result;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    if (widget.contactId != null) {
      final match = appState.contacts.where((c) => c.id == widget.contactId);
      if (match.isNotEmpty) _phoneCtrl.text = match.first.phone;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _motifCtrl.dispose();
    super.dispose();
  }

  Contact? _matchedContact(AppState appState) {
    final normalized = _phoneCtrl.text.replaceAll(' ', '');
    if (normalized.isEmpty) return null;
    return appState.findContactByPhone(normalized);
  }

  num get _amountNum => num.tryParse(_amountCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
  num get _total => _amountNum + MockData.transferFee;

  bool _validateStep1(AppState appState) {
    final matched = _matchedContact(appState);
    setState(() {
      _phoneError = _phoneCtrl.text.trim().isEmpty ? 'Entrez un numéro de destinataire.' : null;
      _nameError = (matched == null && _phoneCtrl.text.trim().isNotEmpty && _nameCtrl.text.trim().isEmpty)
          ? 'Entrez le nom du destinataire.'
          : null;
      if (_amountNum == 0) {
        _amountError = 'Entrez un montant valide.';
      } else if (_total > (appState.user?.balance ?? 0)) {
        _amountError = 'Solde insuffisant pour ce transfert.';
      } else if (_amountNum > MockData.dailyTransferLimit) {
        _amountError = 'Le plafond journalier est de ${Formatters.cfa(MockData.dailyTransferLimit)}.';
      } else {
        _amountError = null;
      }
    });
    return _phoneError == null && _nameError == null && _amountError == null;
  }

  void _openContactPicker(AppState appState) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return SafeArea(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: appState.contacts.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final c = appState.contacts[i];
              return ListTile(
                leading: AppAvatar(initials: c.initials, size: 38),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                subtitle: Text(c.phone, style: const TextStyle(fontSize: 12)),
                onTap: () {
                  setState(() {
                    _phoneCtrl.text = c.phone;
                    _phoneError = null;
                    _nameError = null;
                  });
                  Navigator.of(context).pop();
                },
              );
            },
          ),
        );
      },
    );
  }

  /// Sends the transfer, handing the typed PIN to the server to judge.
  ///
  /// This screen no longer decides whether the PIN is right — it cannot,
  /// and pretending otherwise is what made every account's PIN 1234.
  Future<void> _submitTransfer(AppState appState) async {
    if (_pin.length != 4 || _submitting) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final matched = _matchedContact(appState);
      final recipient = matched ??
          await appState.addContact(name: _nameCtrl.text.trim(), phone: _phoneCtrl.text.trim());
      final result = await appState.sendMoney(
        contact: recipient,
        amount: _amountNum,
        motif: _motifCtrl.text.trim(),
        pin: _pin,
      );
      if (!mounted) return;
      setState(() {
        _result = (ref: result.ref, total: result.total, recipient: recipient);
        _submitting = false;
        _step = 3;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.message;
        // A rejected PIN should be retypeable straight away.
        _pin = '';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Transfert impossible pour le moment.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final matchedContact = _matchedContact(appState);

    return Scaffold(
      backgroundColor: AppColors.slate100,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(_step == 3 ? Icons.close : Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            if (_step == 1 || _step == 3) {
              context.pop();
            } else {
              setState(() => _step -= 1);
            }
          },
        ),
        title: Text(switch (_step) {
          1 => "Envoyer de l'argent",
          2 => 'Récapitulatif',
          _ => 'Transfert effectué',
        }),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StepHeader(steps: _steps, current: _step),
              const SizedBox(height: 22),
              if (_step == 1) _buildStep1(appState, matchedContact),
              if (_step == 2) _buildStep2(appState, matchedContact),
              if (_step == 3 && _result != null) _buildSuccessStep(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(AppState appState, Contact? matchedContact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('DESTINATAIRE'),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(hintText: '+228 90 12 34 56', errorText: _phoneError),
                onChanged: (_) => setState(() => _phoneError = null),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              height: 48,
              child: OutlinedButton(
                onPressed: () => _openContactPicker(appState),
                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                child: const Icon(Icons.contacts_outlined, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (matchedContact != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                AppAvatar(initials: matchedContact.initials, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(matchedContact.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      Text('${matchedContact.phone} · ${matchedContact.accountRef}',
                          style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                    ],
                  ),
                ),
                const Icon(Icons.check_circle, color: AppColors.emerald600, size: 20),
              ],
            ),
          )
        else if (_phoneCtrl.text.trim().isNotEmpty) ...[
          const _FieldLabel('NOM DU DESTINATAIRE'),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(hintText: 'ex. Kokou Adjovi', errorText: _nameError),
            onChanged: (_) => setState(() => _nameError = null),
          ),
        ],
        const SizedBox(height: 14),
        const _FieldLabel('MONTANT (FCFA)'),
        TextField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(hintText: '25 000', errorText: _amountError),
          onChanged: (_) => setState(() => _amountError = null),
        ),
        const SizedBox(height: 6),
        Text('Plafond journalier : ${Formatters.cfa(MockData.dailyTransferLimit)}',
            style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
        const SizedBox(height: 14),
        const _FieldLabel('MOTIF (OPTIONNEL)'),
        TextField(controller: _motifCtrl, decoration: const InputDecoration(hintText: 'ex. Remboursement repas...')),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: AppColors.amber50, borderRadius: BorderRadius.circular(14)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Frais de transfert', style: TextStyle(color: AppColors.amber700, fontSize: 13)),
              Text(Formatters.cfa(MockData.transferFee),
                  style: const TextStyle(color: AppColors.amber700, fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () {
            if (_validateStep1(appState)) setState(() => _step = 2);
          },
          child: const Text('Continuer →'),
        ),
      ],
    );
  }

  Widget _buildStep2(AppState appState, Contact? matchedContact) {
    final name = matchedContact?.name ?? _nameCtrl.text.trim();
    final initials = matchedContact?.initials ?? (name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              AppAvatar(initials: initials, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.isEmpty ? 'Destinataire' : name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    Text(matchedContact?.accountRef ?? _phoneCtrl.text, style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border.all(color: AppColors.slate200), borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              _summaryRow('Montant envoyé', Formatters.cfa(_amountNum)),
              const SizedBox(height: 8),
              _summaryRow('Frais', Formatters.cfa(MockData.transferFee)),
              if (_motifCtrl.text.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                _summaryRow('Motif', _motifCtrl.text.trim()),
              ],
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1)),
              _summaryRow('Total débité', Formatters.cfa(_total), bold: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.brand50, borderRadius: BorderRadius.circular(14)),
          child: const Row(
            children: [
              Icon(Icons.lock_outline, size: 15, color: AppColors.brand700),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Validez avec votre code PIN à 4 chiffres. Le transfert est instantané et irréversible.',
                  style: TextStyle(color: AppColors.brand700, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _FieldLabel('CODE PIN'),
        const SizedBox(height: 4),
        Center(
          child: PinPad(
            length: 4,
            value: _pin,
            autoFocus: true,
            error: _submitError != null,
            onChanged: (v) => setState(() {
              _pin = v;
              _submitError = null;
            }),
          ),
        ),
        if (_submitError != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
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
                      _submitError!,
                      style: const TextStyle(
                          color: AppColors.rose600, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: (_pin.length == 4 && !_submitting) ? () => _submitTransfer(appState) : null,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Confirmer le transfert'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => context.pop(), child: const Text('Annuler')),
      ],
    );
  }

  Widget _buildSuccessStep() {
    final r = _result!;
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(color: AppColors.emerald50, shape: BoxShape.circle),
          child: const Icon(Icons.check_circle, color: AppColors.emerald600, size: 42),
        ),
        const SizedBox(height: 16),
        Text('${Formatters.cfa(_amountNum)} envoyés !', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('${r.recipient.name} a été notifié instantanément',
            style: const TextStyle(color: AppColors.slate500, fontSize: 13), textAlign: TextAlign.center),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Référence de transaction', style: TextStyle(color: AppColors.slate500, fontSize: 12)),
              Text(r.ref, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1)),
              _summaryRow('Montant', Formatters.cfa(_amountNum)),
              const SizedBox(height: 6),
              _summaryRow('Frais', Formatters.cfa(MockData.transferFee)),
              const SizedBox(height: 6),
              _summaryRow('Date', _formattedNow()),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            // Shares the receipt rather than claiming to save a file that
            // was never written. The button used to show "Reçu enregistré"
            // and do nothing at all.
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text: _receiptText(r),
                subject: 'Reçu easyExchange ${r.ref}',
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text('Partager le reçu'),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => context.go('/'),
          child: const Text('Retour au tableau de bord'),
        ),
      ],
    );
  }

  /// The receipt as plain text — everything a user would want to forward to
  /// the person they paid.
  String _receiptText(({String ref, num total, Contact recipient}) r) {
    return [
      'Reçu easyExchange',
      'Référence : ${r.ref}',
      'Destinataire : ${r.recipient.name} (${r.recipient.phone})',
      'Montant : ${Formatters.cfa(_amountNum)}',
      'Frais : ${Formatters.cfa(r.total - _amountNum)}',
      'Total débité : ${Formatters.cfa(r.total)}',
      'Date : ${Formatters.dateTimeFull(DateTime.now())}',
    ].join('\n');
  }

  static String _formattedNow() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} à '
        '${now.hour.toString().padLeft(2, '0')}h${now.minute.toString().padLeft(2, '0')}';
  }

  static Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: bold ? AppColors.slate900 : AppColors.slate500, fontSize: bold ? 13.5 : 13, fontWeight: bold ? FontWeight.w600 : FontWeight.normal)),
        Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: bold ? 14.5 : 13, color: bold ? AppColors.brand700 : AppColors.slate900)),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500, letterSpacing: 0.3),
      ),
    );
  }
}
