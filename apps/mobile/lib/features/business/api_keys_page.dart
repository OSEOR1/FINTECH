import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/fade_in.dart';
import '../../data/models/api_key.dart';
import '../../state/app_state.dart';

/// Business-only screen for managing integration keys.
///
/// A freshly created key is shown in full exactly once — the backend never
/// re-serves the plaintext, so if the reveal is dismissed the user has to
/// generate a new one.
class ApiKeysPage extends StatefulWidget {
  const ApiKeysPage({super.key});

  @override
  State<ApiKeysPage> createState() => _ApiKeysPageState();
}

class _ApiKeysPageState extends State<ApiKeysPage> {
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      await context.read<AppState>().loadBusinessData();
    } on ApiException catch (e) {
      _loadError = e.message;
    } catch (_) {
      _loadError = 'Impossible de charger les clés.';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final keys = app.apiKeys;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Clés d'API"),
        actions: [
          IconButton(
            tooltip: 'Nouvelle clé',
            icon: const Icon(Icons.add_rounded),
            onPressed: _loading ? null : () => _createDialog(),
          ),
        ],
      ),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.brand600,
        child: _loading && keys.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppColors.brand600))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  const FadeIn(
                    child: Text(
                      "Chaque clé permet à vos systèmes (POS, caisse, site) d'appeler l'API easyExchange en votre nom. Ne partagez jamais une clé — révoquez-la si elle fuite.",
                      style: TextStyle(color: AppColors.slate600, fontSize: 12.5, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_loadError != null) _ErrorBanner(message: _loadError!, onRetry: _load),
                  if (keys.isEmpty && _loadError == null)
                    const _EmptyState(
                      icon: Icons.vpn_key_outlined,
                      title: "Pas encore de clé d'API",
                      body: 'Créez-en une pour commencer à intégrer easyExchange à votre POS ou à votre site.',
                    ),
                  for (final (i, k) in keys.indexed) ...[
                    FadeIn.staggered(index: i, child: _ApiKeyTile(apiKey: k, onRevoke: () => _confirmRevoke(k))),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
      ),
    );
  }

  Future<void> _createDialog() async {
    final controller = TextEditingController();
    final label = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Nouvelle clé', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Un nom vous aide à retrouver la clé plus tard (site vitrine, caisse Lomé…).',
              style: TextStyle(fontSize: 12.5, color: AppColors.slate500),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Boutique en ligne'),
              onSubmitted: (v) => Navigator.of(dialogContext).pop(v.trim()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Créer', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (label == null || label.isEmpty || !mounted) return;

    try {
      final created = await context.read<AppState>().createApiKey(label: label);
      if (!mounted) return;
      _showReveal(created);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Impossible de créer la clé.');
    }
  }

  Future<void> _confirmRevoke(ApiKey key) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Révoquer cette clé ?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Text(
          "Les systèmes utilisant \"${key.label}\" cesseront de fonctionner immédiatement. L'action est définitive.",
          style: const TextStyle(fontSize: 13, color: AppColors.slate600),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Révoquer',
                style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().revokeApiKey(key.id);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Révocation impossible.');
    }
  }

  Future<void> _showReveal(ApiKeyCreated created) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Clé créée', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(created.label, style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(12)),
              child: SelectableText(
                created.value,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Copiez cette clé maintenant — elle ne sera plus jamais réaffichée. En cas de perte, vous devrez en générer une nouvelle.",
              style: TextStyle(color: AppColors.amber700, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: created.value));
              if (!dialogContext.mounted) return;
              ScaffoldMessenger.of(dialogContext)
                  .showSnackBar(const SnackBar(content: Text('Clé copiée dans le presse-papier.')));
            },
            child: const Text('Copier'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Fermer', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ApiKeyTile extends StatelessWidget {
  const _ApiKeyTile({required this.apiKey, required this.onRevoke});

  final ApiKey apiKey;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppColors.brand50, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: const Icon(Icons.vpn_key_rounded, color: AppColors.brand600, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(apiKey.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(apiKey.masked,
                    style: const TextStyle(color: AppColors.slate500, fontFamily: 'monospace', fontSize: 12)),
                Text(
                  'Créée le ${DateFormat("d MMMM y", 'fr_FR').format(apiKey.createdAt)}',
                  style: const TextStyle(color: AppColors.slate400, fontSize: 11.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Révoquer',
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.rose600, size: 20),
            onPressed: onRevoke,
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: AppColors.slate100, borderRadius: BorderRadius.circular(16)),
              alignment: Alignment.center,
              child: Icon(icon, color: AppColors.slate500),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 4),
            Text(body,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.slate500, fontSize: 12.5, height: 1.4)),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.rose50, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.rose600),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: AppColors.rose600, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}
