import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'state/app_state.dart';
import 'state/auth_state.dart';

class EasyExchangeApp extends StatefulWidget {
  const EasyExchangeApp({super.key, required this.authState, required this.appState});

  final AuthState authState;
  final AppState appState;

  @override
  State<EasyExchangeApp> createState() => _EasyExchangeAppState();
}

class _EasyExchangeAppState extends State<EasyExchangeApp> {
  late final GoRouter _router;

  /// Lets a failed refresh raise a snack bar from anywhere, without every
  /// page having to own that plumbing.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // Built once: recreating a GoRouter throws away the whole navigation
    // stack, which would reset the active tab on every auth notification.
    _router = createRouter(widget.authState);
    widget.appState.addListener(_reportRefreshFailures);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_reportRefreshFailures);
    _router.dispose();
    super.dispose();
  }

  void _reportRefreshFailures() {
    final error = widget.appState.consumeRefreshError();
    if (error == null) return;
    // The notification can land mid-build (refresh completes during a frame),
    // so defer showing until the tree is settled.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messengerKey.currentState?.showSnackBar(SnackBar(content: Text(error)));
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthState>.value(value: widget.authState),
        ChangeNotifierProvider<AppState>.value(value: widget.appState),
      ],
      child: MaterialApp.router(
        title: 'easyExchange',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        scaffoldMessengerKey: _messengerKey,
        routerConfig: _router,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
