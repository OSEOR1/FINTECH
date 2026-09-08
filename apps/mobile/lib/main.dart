import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/api/token_storage.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_colors.dart';
import 'data/auth/auth_api.dart';
import 'data/repository/api_app_repository.dart';
import 'data/repository/mock_app_repository.dart';
import 'state/app_state.dart';
import 'state/auth_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);

  final tokens = TokenStorage();

  // The client needs to tell AuthState when a refresh token is rejected, and
  // AuthState needs the client to log in — the closure below breaks the cycle
  // by resolving `authState` only when it actually fires.
  late final AuthState authState;
  final apiClient = ApiClient(
    tokens: tokens,
    onSessionExpired: () => authState.onSessionExpired(),
  );
  authState = AuthState(tokens: tokens, api: AuthApi(apiClient));

  // Run against the live Spring Boot API by default; pass
  // --dart-define=USE_MOCK_DATA=true to work on the UI with no backend.
  final appState = AppState(
    AppConfig.useMockData ? MockAppRepository() : ApiAppRepository(apiClient),
    // Switching account changes which ledger every request addresses. The
    // client sends it as X-Account-Id; null means "the main one", which is
    // also what the server assumes when the header is absent.
    onActiveAccountChanged: (id) => apiClient.activeAccountId = id,
  );

  await authState.restore();

  runApp(_Bootstrap(authState: authState, appState: appState));
}

/// Keeps [AppState] in step with the session: loads the user's snapshot when
/// they sign in, and clears it when they sign out.
class _Bootstrap extends StatefulWidget {
  const _Bootstrap({required this.authState, required this.appState});

  final AuthState authState;
  final AppState appState;

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  bool _loadedForSession = false;

  @override
  void initState() {
    super.initState();
    widget.authState.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  @override
  void dispose() {
    widget.authState.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final authenticated = widget.authState.isAuthenticated;
    if (authenticated && !_loadedForSession) {
      _loadedForSession = true;
      widget.appState.init();
    } else if (!authenticated && _loadedForSession) {
      _loadedForSession = false;
      widget.appState.reset();
    }
  }

  void _retry() {
    _loadedForSession = true;
    widget.appState.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.authState, widget.appState]),
      builder: (context, _) {
        final auth = widget.authState;
        final app = widget.appState;

        // Signed in but the snapshot is still loading (or failed): the router
        // must not run yet, every screen behind it expects a user.
        if (auth.isAuthenticated && app.loadError != null) {
          return _StatusScreen(
            message: app.loadError!,
            onRetry: _retry,
            onSignOut: auth.logout,
          );
        }
        if (auth.status == AuthStatus.unknown || (auth.isAuthenticated && app.loading)) {
          return const _SplashScreen();
        }

        return EasyExchangeApp(authState: auth, appState: app);
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppColors.slate100,
        body: Center(child: CircularProgressIndicator(color: AppColors.brand600)),
      ),
    );
  }
}

/// Shown when the first load fails — most often the backend simply isn't
/// running yet, so the copy points at that before anything else.
class _StatusScreen extends StatelessWidget {
  const _StatusScreen({required this.message, required this.onRetry, required this.onSignOut});

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppColors.slate100,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.rose50,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.cloud_off_rounded, color: AppColors.rose600),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Connexion au serveur impossible',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.slate900),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.slate500, height: 1.45),
                ),
                const SizedBox(height: 6),
                Text(
                  'API : ${AppConfig.apiBaseUrl}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: AppColors.slate400),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 220,
                  child: ElevatedButton(onPressed: onRetry, child: const Text('Réessayer')),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: 220,
                  child: OutlinedButton(onPressed: onSignOut, child: const Text('Se déconnecter')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
