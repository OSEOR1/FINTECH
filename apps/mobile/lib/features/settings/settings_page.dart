import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
                  onPressed: () {
                    appState.updateProfile(
                      name: _nameCtrl.text,
                      phone: _phoneCtrl.text,
                      email: _emailCtrl.text,
                      language: _language,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil mis à jour')));
                  },
                  child: const Text('Enregistrer les modifications'),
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
