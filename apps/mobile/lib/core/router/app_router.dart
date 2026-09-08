import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/account_page.dart';
import '../../features/accounts/jars_page.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/signup_page.dart';
import '../../features/business/api_keys_page.dart';
import '../../features/business/team_page.dart';
import '../../features/credit/credit_page.dart';
import '../../features/dashboard/dashboard_page.dart';
import '../../features/invoices/invoices_page.dart';
import '../../features/kyc/kyc_page.dart';
import '../../features/payments/payments_page.dart';
import '../../features/recharge/recharge_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/transfers/send_money_flow_page.dart';
import '../../features/transfers/transfers_page.dart';
import '../../features/wallet/wallet_page.dart';
import '../../features/withdraw/withdraw_page.dart';
import '../../shell/app_shell.dart';
import '../../state/auth_state.dart';
import '../theme/app_colors.dart';
import '../widgets/fade_in.dart';

/// Full-screen routes ease in rather than cutting: a short fade with a few
/// pixels of upward travel. The tab routes are deliberately excluded — they
/// live in an IndexedStack where a transition would fight the bottom bar.
CustomTransitionPage<void> _softPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final eased = CurvedAnimation(parent: animation, curve: AppMotion.enter);
      return FadeTransition(
        opacity: eased,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero).animate(eased),
          child: child,
        ),
      );
    },
  );
}

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Routes reachable without a session.
const _publicRoutes = {'/connexion', '/inscription'};

/// App-wide navigation graph.
///
/// The four tabs (Accueil / Transferts / Paiements / Compte) live inside a
/// [StatefulShellRoute] so the bottom bar and each tab's own back-stack
/// persist across navigation — mirroring the mobile mockups. Everything
/// else (send-money wizard, recharge, retrait, crédit, factures, KYC,
/// paramètres) is a full-screen route pushed above the shell, matching how
/// those flows behave as dedicated pages on the web app.
///
/// Every route except [_publicRoutes] requires a session: the API rejects
/// anonymous calls on all of them, so [redirect] sends signed-out users to
/// the login screen rather than letting the UI render and fail.
GoRouter createRouter(AuthState auth) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    // Re-evaluates [redirect] on every login, logout and session expiry.
    refreshListenable: auth,
    redirect: (context, state) {
      // Still reading tokens from disk — hold position, the splash is showing.
      if (auth.status == AuthStatus.unknown) return null;

      final isPublic = _publicRoutes.contains(state.matchedLocation);

      if (!auth.isAuthenticated) return isPublic ? null : '/connexion';
      // Signed in: keep the auth screens out of reach.
      return isPublic ? '/' : null;
    },
    // Without this, an unknown deep link drops the user on go_router's raw
    // default page — English, unstyled, and with no way back.
    errorBuilder: (context, state) => const _RouteNotFoundPage(),
    routes: [
      GoRoute(
        path: '/connexion',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const LoginPage()),
      ),
      GoRoute(
        path: '/inscription',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const SignupPage()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/transferts', builder: (context, state) => const TransfersPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/paiements', builder: (context, state) => const PaymentsPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/compte', builder: (context, state) => const AccountPage()),
          ]),
        ],
      ),
      GoRoute(
        path: '/transferts/envoyer',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) =>
            _softPage(state, SendMoneyFlowPage(contactId: state.uri.queryParameters['contactId'])),
      ),
      GoRoute(
        path: '/portefeuille',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const WalletPage()),
      ),
      GoRoute(
        path: '/recharge',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) =>
            _softPage(state, RechargePage(presetMethod: state.uri.queryParameters['method'])),
      ),
      GoRoute(
        path: '/retrait',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const WithdrawPage()),
      ),
      GoRoute(
        path: '/credit',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const CreditPage()),
      ),
      GoRoute(
        path: '/factures',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(
          state,
          InvoicesPage(
            presetProvider: state.uri.queryParameters['provider'],
            presetCategory: state.uri.queryParameters['category'],
          ),
        ),
      ),
      GoRoute(
        path: '/caisses',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const JarsPage()),
      ),
      GoRoute(
        path: '/kyc',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const KycPage()),
      ),
      GoRoute(
        path: '/parametres',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const SettingsPage()),
      ),
      GoRoute(
        path: '/entreprise/api',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const ApiKeysPage()),
      ),
      GoRoute(
        path: '/entreprise/equipe',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => _softPage(state, const TeamPage()),
      ),
    ],
  );
}

/// Shown for a deep link that matches nothing.
///
/// go_router's default error page is raw, unstyled and offers no way back —
/// fine while developing, wrong in front of a user.
class _RouteNotFoundPage extends StatelessWidget {
  const _RouteNotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate100,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off_outlined, size: 40, color: AppColors.slate300),
              const SizedBox(height: 14),
              const Text('Page introuvable',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text(
                "Ce lien ne correspond à aucune page de l'application.",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.slate500, fontSize: 13),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/'),
                child: const Text('Retour au tableau de bord'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
