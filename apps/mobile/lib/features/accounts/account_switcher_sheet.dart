import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/account.dart';
import '../../state/app_state.dart';

/// Lets the user switch which account the app is acting as, and open a new one.
///
/// Jars are deliberately absent: they are envelopes inside an account, not
/// accounts you can *be*. They live on the Caisses screen instead.
Future<void> showAccountSwitcher(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => const _AccountSwitcherSheet(),
  );
}

class _AccountSwitcherSheet extends StatelessWidget {
  const _AccountSwitcherSheet();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final accounts = app.switchableAccounts;
    final active = app.activeAccount;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Vos comptes',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: AppColors.slate400),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final account in accounts) ...[
              _AccountRow(
                account: account,
                selected: account.id == active?.id,
                onTap: () async {
                  Navigator.of(context).pop();
                  await app.setActiveAccount(account.isMain ? null : account.id);
                },
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 6),
            OutlinedButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Ouvrir un compte secondaire'),
              onPressed: () async {
                Navigator.of(context).pop();
                await showCreateAccountSheet(context, kind: AccountKind.sub);
              },
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.savings_outlined, size: 18),
              label: const Text('Gérer mes caisses'),
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/caisses');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account, required this.selected, required this.onTap});

  final Account account;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.brand50 : Colors.white,
          border: Border.all(color: selected ? AppColors.brand400 : AppColors.slate200),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.brand50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                account.isMain ? Icons.account_balance_wallet_outlined : Icons.wallet_outlined,
                size: 19,
                color: AppColors.brand600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Text(account.accountNumber ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Formatters.cfa(account.balance),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                if (selected)
                  const Text('Actif',
                      style: TextStyle(
                          color: AppColors.brand600, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Creates a sub-account or a jar. One sheet for both, because the only real
/// difference is whether a savings goal makes sense.
Future<void> showCreateAccountSheet(BuildContext context, {required AccountKind kind}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _CreateAccountSheet(kind: kind),
  );
}

class _CreateAccountSheet extends StatefulWidget {
  const _CreateAccountSheet({required this.kind});

  final AccountKind kind;

  @override
  State<_CreateAccountSheet> createState() => _CreateAccountSheetState();
}

class _CreateAccountSheetState extends State<_CreateAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _label = TextEditingController();
  final _target = TextEditingController();
  bool _submitting = false;
  String? _error;

  bool get _isJar => widget.kind == AccountKind.jar;

  @override
  void dispose() {
    _label.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final raw = _target.text.replaceAll(' ', '').replaceAll(',', '.');
    try {
      await context.read<AppState>().createAccount(
            kind: widget.kind,
            label: _label.text.trim(),
            targetAmount: _isJar && raw.isNotEmpty ? num.tryParse(raw) : null,
          );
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
        _error = 'Création impossible pour le moment.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(_isJar ? 'Nouvelle caisse' : 'Nouveau compte secondaire',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: AppColors.slate400),
                ),
              ],
            ),
            Text(
              _isJar
                  ? "Une caisse met de l'argent de côté à l'intérieur de votre compte. "
                      'Vous pouvez payer directement depuis une caisse.'
                  : 'Un compte secondaire a son propre numéro et son propre historique — '
                      'pratique pour séparer une activité de vos dépenses personnelles.',
              style: const TextStyle(color: AppColors.slate500, fontSize: 12.5, height: 1.45),
            ),
            const SizedBox(height: 16),
            Text(_isJar ? 'Nom de la caisse' : 'Nom du compte',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.slate600)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _label,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: _isJar ? 'Loyer, Voyage, Scolarité…' : 'Boutique, Freelance…'),
              validator: (v) {
                final text = (v ?? '').trim();
                if (text.isEmpty) return 'Le nom est requis.';
                if (text.length > 40) return 'Le nom est trop long.';
                return null;
              },
            ),
            if (_isJar) ...[
              const SizedBox(height: 12),
              const Text('Objectif (facultatif)',
                  style: TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.slate600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _target,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: '120 000', suffixText: 'FCFA'),
                validator: (v) {
                  final raw = (v ?? '').replaceAll(' ', '').replaceAll(',', '.');
                  if (raw.isEmpty) return null;
                  final n = num.tryParse(raw);
                  if (n == null || n <= 0) return 'Objectif invalide.';
                  return null;
                },
              ),
            ],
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
                        child: Text(_error!,
                            style: const TextStyle(
                                color: AppColors.rose600, fontSize: 12, fontWeight: FontWeight.w600)),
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
                  : Text(_isJar ? 'Créer la caisse' : 'Ouvrir le compte'),
            ),
          ],
        ),
      ),
    );
  }
}
