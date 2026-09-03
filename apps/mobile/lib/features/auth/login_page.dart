import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/auth_state.dart';
import 'widgets/auth_scaffold.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthState>();
    if (auth.busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await auth.login(email: _email.text.trim(), password: _password.text);
    // The router's redirect takes over on success; nothing to navigate here.
    if (!ok && mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();

    return AuthScaffold(
      // No emoji here either — see home_balance_header.dart for why the wave
      // hand is a Material icon instead of a codepoint.
      title: 'Bon retour',
      subtitle: 'Connectez-vous pour accéder à votre portefeuille et à vos transferts.',
      // Wrap, not Row: at 320 px the prompt and the link together exceed the
      // sheet's width and a Row overflows instead of moving to two lines.
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Pas encore de compte ?', style: TextStyle(color: AppColors.slate500, fontSize: 13)),
          TextButton(
            onPressed: auth.busy
                ? null
                : () {
                    auth.clearError();
                    context.go('/inscription');
                  },
            child: const Text(
              'Créer un compte',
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
              const AuthFieldLabel('Mot de passe'),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: AppColors.slate400,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (value) => (value ?? '').isEmpty ? 'Un mot de passe est requis.' : null,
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
                    : const Text('Se connecter'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

