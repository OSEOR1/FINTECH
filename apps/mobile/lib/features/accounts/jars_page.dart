import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/fade_in.dart';
import '../../data/models/account.dart';
import '../../state/app_state.dart';
import 'account_switcher_sheet.dart';

/// Wise-style envelopes: money set aside inside an account, and spendable
/// straight from the envelope.
class JarsPage extends StatelessWidget {
  const JarsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final jars = app.jars;
    final setAside = jars.fold<num>(0, (sum, j) => sum + j.balance);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes caisses'),
        actions: [
          IconButton(
            tooltip: 'Nouvelle caisse',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showCreateAccountSheet(context, kind: AccountKind.jar),
          ),
        ],
      ),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: app.refresh,
        color: AppColors.brand600,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            FadeIn(
              child: AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.emerald50,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.savings_outlined, color: AppColors.emerald600, size: 21),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mis de côté',
                              style: TextStyle(color: AppColors.slate500, fontSize: 12.5)),
                          Text('Toujours disponible pour payer',
                              style: TextStyle(color: AppColors.slate400, fontSize: 11)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(Formatters.cfa(setAside),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (jars.isEmpty)
              FadeIn.staggered(index: 1, child: const _EmptyState())
            else
              for (final (i, jar) in jars.indexed)
                FadeIn.staggered(
                  index: i + 1,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _JarCard(jar: jar, app: app),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          children: [
            const Icon(Icons.savings_outlined, size: 34, color: AppColors.slate300),
            const SizedBox(height: 12),
            const Text('Aucune caisse pour le moment',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 6),
            const Text(
              "Une caisse met de l'argent de côté pour un but précis — le loyer, "
              'la scolarité, un voyage — sans le sortir de votre compte.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.slate500, fontSize: 12.5, height: 1.45),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Créer ma première caisse'),
              onPressed: () => showCreateAccountSheet(context, kind: AccountKind.jar),
            ),
          ],
        ),
      ),
    );
  }
}

class _JarCard extends StatelessWidget {
  const _JarCard({required this.jar, required this.app});

  final Account jar;
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final progress = jar.progress;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.emerald50,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.savings_outlined, color: AppColors.emerald600, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(jar.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    Text(
                      jar.targetAmount == null
                          ? 'Sans objectif'
                          : 'Objectif ${Formatters.cfa(jar.targetAmount!)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.slate400, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(Formatters.cfa(jar.balance),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.slate400),
                tooltip: 'Options',
                onSelected: (value) {
                  if (value == 'rename') _rename(context);
                  if (value == 'close') _close(context);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Renommer')),
                  PopupMenuItem(value: 'close', child: Text('Clôturer')),
                ],
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: AppColors.slate100,
                valueColor: AlwaysStoppedAnimation(
                  jar.goalReached ? AppColors.emerald600 : AppColors.brand600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              jar.goalReached
                  ? 'Objectif atteint 🎉'
                  : '${(progress * 100).round()} % — il reste '
                      '${Formatters.cfa(jar.targetAmount! - jar.balance)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: jar.goalReached ? AppColors.emerald600 : AppColors.slate500,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                  label: const Text('Alimenter', style: TextStyle(fontSize: 12.5)),
                  onPressed: () => _move(context, toJar: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                  label: const Text('Retirer', style: TextStyle(fontSize: 12.5)),
                  onPressed: jar.balance <= 0 ? null : () => _move(context, toJar: false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _move(BuildContext context, {required bool toJar}) async {
    final main = app.mainAccount;
    if (main == null) return;
    final available = toJar ? main.balance : jar.balance;
    await showMoveSheet(
      context,
      title: toJar ? 'Alimenter « ${jar.label} »' : 'Retirer de « ${jar.label} »',
      available: available,
      fromLabel: toJar ? main.label : jar.label,
      toLabel: toJar ? jar.label : main.label,
      onMove: (amount) => app.moveBetweenAccounts(
        fromAccountId: toJar ? main.id : jar.id,
        toAccountId: toJar ? jar.id : main.id,
        amount: amount,
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final controller = TextEditingController(text: jar.label);
    final newLabel = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Renommer la caisse',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annuler', style: TextStyle(color: AppColors.slate500)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Enregistrer', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (newLabel != null && newLabel.isNotEmpty) await app.renameAccount(jar.id, newLabel);
  }

  Future<void> _close(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Clôturer cette caisse ?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Text(
          jar.balance > 0
              ? 'Les ${Formatters.cfa(jar.balance)} qui restent seront reversés '
                  'sur votre compte principal.'
              : 'La caisse sera retirée de votre liste.',
          style: const TextStyle(fontSize: 13.5, color: AppColors.slate600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler', style: TextStyle(color: AppColors.slate500)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clôturer',
                style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) await app.closeAccount(jar.id);
  }
}

/// Moves money between two of the user's own pockets. No PIN and no fee:
/// nothing leaves the user, so there is nothing to authorise or charge.
Future<void> showMoveSheet(
  BuildContext context, {
  required String title,
  required num available,
  required String fromLabel,
  required String toLabel,
  required Future<void> Function(num amount) onMove,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => _MoveSheet(
      title: title,
      available: available,
      fromLabel: fromLabel,
      toLabel: toLabel,
      onMove: onMove,
    ),
  );
}

class _MoveSheet extends StatefulWidget {
  const _MoveSheet({
    required this.title,
    required this.available,
    required this.fromLabel,
    required this.toLabel,
    required this.onMove,
  });

  final String title;
  final num available;
  final String fromLabel;
  final String toLabel;
  final Future<void> Function(num amount) onMove;

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  final _amount = TextEditingController();
  bool _submitting = false;
  String? _error;

  num get _value => num.tryParse(_amount.text) ?? 0;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_value <= 0) {
      setState(() => _error = 'Entrez un montant valide.');
      return;
    }
    if (_value > widget.available) {
      setState(() => _error = 'Solde insuffisant sur « ${widget.fromLabel} ».');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onMove(_value);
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
        _error = 'Transfert impossible pour le moment.';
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(widget.fromLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.slate500, fontSize: 12.5)),
              ),
              const Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.slate400),
              Expanded(
                child: Text(widget.toLabel,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.slate500, fontSize: 12.5)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(hintText: '10 000', suffixText: 'FCFA', errorText: _error),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 6),
          Text('Disponible : ${Formatters.cfa(widget.available)}',
              style: const TextStyle(color: AppColors.slate400, fontSize: 11.5)),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Transférer'),
          ),
        ],
      ),
    );
  }
}
