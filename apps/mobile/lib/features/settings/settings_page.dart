import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_card.dart';
import '../../state/app_state.dart';
import '../../state/auth_state.dart';

const _languages = ['Français', 'English', 'Ewé'];

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late String _language;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user!;
    _nameCtrl = TextEditingController(text: user.name);
    _phoneCtrl = TextEditingController(text: user.phone);
    _emailCtrl = TextEditingController(text: user.email);
    _language = user.language;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  /// Saves, then reports what actually happened.
  ///
  /// The previous version called this without awaiting and showed
  /// "Profil mis à jour" on the following line, so a rejected email or a
  /// dropped connection still read as saved.
  Future<void> _save(AppState appState) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await appState.updateProfile(
        name: _nameCtrl.text,
        phone: _phoneCtrl.text,
        email: _emailCtrl.text,
        language: _language,
      );
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Profil mis à jour')));
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Enregistrement impossible pour le moment.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user!;

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      backgroundColor: AppColors.slate100,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          AppCard(
            child: Row(
              children: [
                AppAvatar(initials: user.initials, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      Text('${user.levelLabel} · ${user.accountNumber}', style: const TextStyle(color: AppColors.slate400, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Informations personnelles', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 12),
                const _Label('Nom complet'),
                TextField(controller: _nameCtrl),
                const SizedBox(height: 12),
                const _Label('Téléphone'),
                TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone),
                const SizedBox(height: 12),
                const _Label('Email'),
                TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                const _Label('Langue'),
                DropdownButtonFormField<String>(
                  initialValue: _language,
                  items: _languages.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                  onChanged: (v) => setState(() => _language = v ?? _language),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  // Awaited, and only reported as saved if it actually was.
                  // This used to fire and forget, then claim success on the
                  // very next line whatever the server said.
                  onPressed: _saving ? null : () => _save(appState),
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Enregistrer les modifications'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                      Text('Recevoir des alertes sur vos transactions', style: TextStyle(color: AppColors.slate400, fontSize: 11.5)),
                    ],
                  ),
                ),
                Switch(
                  value: user.notificationsEnabled,
                  onChanged: (_) => appState.toggleSecurity('notificationsEnabled'),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.brand600,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _PinCard(pinSet: appState.pinSet ?? false),
          const SizedBox(height: 16),
          // Deliberately last, framed as danger and requiring the current
          // password inside the confirm sheet — the API rejects any other
          // attempt anyway.
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Zone dangereuse',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.rose600)),
                const SizedBox(height: 4),
                const Text(
                  "La suppression est immédiate et définitive. Vos transactions, contacts et clés d'API seront effacés.",
                  style: TextStyle(color: AppColors.slate500, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.rose600),
                  label: const Text('Supprimer mon compte',
                      style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.rose500.withValues(alpha: 0.35)),
                  ),
                  onPressed: () => _deleteAccount(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _deleteAccount(BuildContext context) async {
  final passwordCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool submitting = false;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(builder: (dialogContext, setState) {
        Future<void> submit() async {
          if (!(formKey.currentState?.validate() ?? false)) return;
          setState(() {
            submitting = true;
            error = null;
          });
          final ok = await dialogContext.read<AuthState>().deleteAccount(password: passwordCtrl.text);
          if (!dialogContext.mounted) return;
          if (ok) {
            // Router redirect handles the navigation. Dismiss the dialog first
            // so the settings screen doesn't briefly show under the confetti.
            Navigator.of(dialogContext).pop();
          } else {
            setState(() {
              submitting = false;
              error = dialogContext.read<AuthState>().error ?? 'Suppression impossible.';
            });
          }
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Supprimer votre compte ?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Cette action est irréversible. Confirmez avec votre mot de passe actuel pour continuer.",
                  style: TextStyle(fontSize: 13, color: AppColors.slate600),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passwordCtrl,
                  obscureText: true,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe'),
                  validator: (v) => (v ?? '').isEmpty ? 'Requis.' : null,
                  onFieldSubmitted: (_) => submit(),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(error!,
                        style: const TextStyle(
                            color: AppColors.rose600, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: submitting ? null : submit,
              child: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.rose600))
                  : const Text('Supprimer',
                      style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700)),
            ),
          ],
        );
      });
    },
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
    );
  }
}

/// Lets the user choose the code that authorises their payments.
///
/// This card exists because the PIN became real: it is hashed and verified
/// server-side, so there is now something to set. Before, every account's
/// PIN was the constant 1234 compiled into the app, and there was nothing
/// to configure because there was nothing to configure it against.
class _PinCard extends StatelessWidget {
  const _PinCard({required this.pinSet});

  final bool pinSet;

  @override
  Widget build(BuildContext context) {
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
                  color: pinSet ? AppColors.emerald50 : AppColors.amber50,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  pinSet ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
                  size: 18,
                  color: pinSet ? AppColors.emerald600 : AppColors.amber700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Code PIN de paiement',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    Text(
                      pinSet
                          ? 'Défini. Demandé à chaque opération.'
                          : "Non défini — requis pour envoyer de l'argent.",
                      style: TextStyle(
                        color: pinSet ? AppColors.slate500 : AppColors.amber700,
                        fontSize: 12,
                        fontWeight: pinSet ? FontWeight.w500 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _showSetPinDialog(context),
            child: Text(pinSet ? 'Modifier mon code PIN' : 'Définir mon code PIN'),
          ),
        ],
      ),
    );
  }
}

Future<void> _showSetPinDialog(BuildContext context) async {
  final passwordCtrl = TextEditingController();
  final pinCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool submitting = false;
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(builder: (dialogContext, setState) {
        Future<void> submit() async {
          if (!(formKey.currentState?.validate() ?? false)) return;
          setState(() {
            submitting = true;
            error = null;
          });
          final messenger = ScaffoldMessenger.of(context);
          try {
            await dialogContext
                .read<AppState>()
                .setPin(password: passwordCtrl.text, pin: pinCtrl.text);
            if (!dialogContext.mounted) return;
            Navigator.of(dialogContext).pop();
            messenger.showSnackBar(const SnackBar(content: Text('Code PIN enregistré')));
          } on ApiException catch (e) {
            if (!dialogContext.mounted) return;
            setState(() {
              submitting = false;
              error = e.message;
            });
          } catch (_) {
            if (!dialogContext.mounted) return;
            setState(() {
              submitting = false;
              error = 'Enregistrement impossible pour le moment.';
            });
          }
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Code PIN de paiement',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  // Changing what authorises payments has to be authorised by
                  // something else, or a stolen session could just replace it.
                  'Confirmez avec votre mot de passe, puis choisissez 4 chiffres.',
                  style: TextStyle(color: AppColors.slate500, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe'),
                  validator: (v) => (v ?? '').isEmpty ? 'Le mot de passe est requis.' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: pinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: 'Nouveau code PIN', counterText: ''),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (!RegExp(r'^[0-9]{4}$').hasMatch(text)) return 'Entrez 4 chiffres.';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: 'Confirmer', counterText: ''),
                  validator: (v) => (v ?? '').trim() == pinCtrl.text.trim()
                      ? null
                      : 'Les codes ne correspondent pas.',
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(error!,
                        style: const TextStyle(
                            color: AppColors.rose600, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler', style: TextStyle(color: AppColors.slate500)),
            ),
            TextButton(
              onPressed: submitting ? null : submit,
              child: const Text('Enregistrer', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      });
    },
  );
}
