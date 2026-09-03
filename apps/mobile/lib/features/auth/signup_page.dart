import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/auth_state.dart';
import 'widgets/auth_scaffold.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthState>();
    if (auth.busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await auth.register(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      password: _password.text,
    );
    if (!ok && mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();

    return AuthScaffold(
      title: 'Créer votre compte',
      subtitle: 'Quelques informations et votre portefeuille easyExchange est prêt.',
      // Wrap, not Row: at 320 px the prompt and the link together exceed the
      // sheet's width and a Row overflows instead of moving to two lines.
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Déjà inscrit ?', style: TextStyle(color: AppColors.slate500, fontSize: 13)),
          TextButton(
            onPressed: auth.busy
                ? null
                : () {
                    auth.clearError();
                    context.go('/connexion');
                  },
            child: const Text(
              'Se connecter',
              style: TextStyle(color: AppColors.brand600, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.error != null) AuthErrorBanner(message: auth.error!),
              const AuthFieldLabel('Nom complet'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(hintText: 'Afi Koami'),
                validator: (value) => (value?.trim() ?? '').isEmpty ? 'Le nom est requis.' : null,
              ),
              const SizedBox(height: 16),
              const AuthFieldLabel('Email'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(hintText: 'vous@exemple.com'),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Un email est requis.';
                  if (!v.contains('@') || !v.contains('.')) return 'Email invalide.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const AuthFieldLabel('Téléphone'),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: const InputDecoration(hintText: '+228 90 00 00 00'),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Le téléphone est requis.';
                  if (v.replaceAll(RegExp(r'[^0-9]'), '').length < 8) return 'Numéro invalide.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const AuthFieldLabel('Mot de passe'),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Au moins 8 caractères',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.slate400,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                // Mirrors the backend's @Size(min = 8) so the user finds out
                // before the round-trip rather than after it.
                validator: (value) {
                  final v = value ?? '';
                  if (v.isEmpty) return 'Un mot de passe est requis.';
                  if (v.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères.';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: auth.busy ? null : _submit,
                child: auth.busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Créer mon compte'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
