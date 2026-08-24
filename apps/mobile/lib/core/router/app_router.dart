import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/account_page.dart';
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

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// App-wide navigation graph.
///
/// The four tabs (Accueil / Transferts / Paiements / Compte) live inside a
/// [StatefulShellRoute] so the bottom bar and each tab's own back-stack
/// persist across navigation — mirroring the mobile mockups. Everything
/// else (send-money wizard, recharge, retrait, crédit, factures, KYC,
/// paramètres) is a full-screen route pushed above the shell, matching how
/// those flows behave as dedicated pages on the web app.
final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  routes: [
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
      builder: (context, state) => SendMoneyFlowPage(contactId: state.uri.queryParameters['contactId']),
    ),
    GoRoute(
      path: '/portefeuille',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const WalletPage(),
    ),
    GoRoute(
      path: '/recharge',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => RechargePage(presetMethod: state.uri.queryParameters['method']),
    ),
    GoRoute(
      path: '/retrait',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const WithdrawPage(),
    ),
    GoRoute(
      path: '/credit',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const CreditPage(),
    ),
    GoRoute(
      path: '/factures',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const InvoicesPage(),
    ),
    GoRoute(
      path: '/kyc',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const KycPage(),
    ),
    GoRoute(
      path: '/parametres',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => const SettingsPage(),
    ),
  ],
);
