import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_avatar.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/fade_in.dart';
import '../../data/models/team_member.dart';
import '../../state/app_state.dart';

/// Business-only screen for inviting and managing team members.
///
/// Kept intentionally close to [ApiKeysPage] visually so the two settings
/// entries feel like siblings rather than one-offs.
class TeamPage extends StatefulWidget {
  const TeamPage({super.key});

  @override
  State<TeamPage> createState() => _TeamPageState();
}

class _TeamPageState extends State<TeamPage> {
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
      _loadError = "Impossible de charger l'équipe.";
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final members = context.watch<AppState>().teamMembers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Équipe'),
        actions: [
          IconButton(
            tooltip: 'Inviter',
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: _loading ? null : _inviteDialog,
          ),
        ],
      ),
      backgroundColor: AppColors.slate100,
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.brand600,
        child: _loading && members.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppColors.brand600))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  const FadeIn(
                    child: Text(
                      "Invitez vos collaborateurs à opérer sur ce compte entreprise (caissiers, comptable, responsable). Chaque personne garde son propre accès.",
                      style: TextStyle(color: AppColors.slate600, fontSize: 12.5, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_loadError != null)
                    _ErrorBanner(message: _loadError!, onRetry: _load),
                  if (members.isEmpty && _loadError == null)
                    const _EmptyState(
                      icon: Icons.groups_outlined,
                      title: 'Pas encore de membre',
                      body: "Invitez la première personne pour partager la gestion du compte.",
                    ),
                  for (final (i, m) in members.indexed) ...[
                    FadeIn.staggered(index: i, child: _MemberTile(member: m, onRemove: () => _confirmRemove(m))),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
      ),
    );
  }

  Future<void> _inviteDialog() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final role = TextEditingController(text: 'Collaborateur');
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Inviter un membre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nom complet', hintText: 'Ama Sena'),
                validator: (v) => (v?.trim() ?? '').isEmpty ? 'Le nom est requis.' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email', hintText: 'ama@entreprise.tg'),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return "L'email est requis.";
                  if (!t.contains('@') || !t.contains('.')) return 'Email invalide.';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: role,
                decoration: const InputDecoration(labelText: 'Rôle', hintText: 'Caissier, comptable…'),
                validator: (v) => (v?.trim() ?? '').isEmpty ? 'Le rôle est requis.' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Inviter', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    try {
      await context.read<AppState>().inviteTeamMember(
            name: name.text.trim(),
            email: email.text.trim(),
            role: role.text.trim(),
          );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack("Invitation impossible pour le moment.");
    }
  }

  Future<void> _confirmRemove(TeamMember member) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Retirer ce membre ?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: Text(
          "${member.name} perdra tout accès au compte. Vous pourrez toujours l'inviter à nouveau plus tard.",
          style: const TextStyle(fontSize: 13, color: AppColors.slate600),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Retirer',
                style: TextStyle(color: AppColors.rose600, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().removeTeamMember(member.id);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Retrait impossible.');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member, required this.onRemove});

  final TeamMember member;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isActive = member.status == TeamMemberStatus.active;
    return AppCard(
      child: Row(
        children: [
          AppAvatar(initials: member.initials),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(member.email, style: const TextStyle(color: AppColors.slate500, fontSize: 12)),
                Text(
                  '${member.role} · ${isActive ? "Actif" : "Invitation envoyée"}',
                  style: TextStyle(
                    color: isActive ? AppColors.emerald600 : AppColors.slate400,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Ajouté le ${DateFormat("d MMMM y", 'fr_FR').format(member.createdAt)}',
                  style: const TextStyle(color: AppColors.slate400, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Retirer',
            icon: const Icon(Icons.close_rounded, color: AppColors.slate500, size: 20),
            onPressed: onRemove,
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
