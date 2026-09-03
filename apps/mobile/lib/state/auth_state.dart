import 'package:flutter/foundation.dart';

import '../core/api/api_exception.dart';
import '../core/api/token_storage.dart';
import '../core/config/app_config.dart';
import '../data/auth/auth_api.dart';
import '../data/models/user_profile.dart';

enum AuthStatus {
  /// Still reading the stored token pair from disk.
  unknown,
  authenticated,
  unauthenticated,
}

/// Owns the session: who is signed in, and the transitions in and out.
///
/// Deliberately separate from [AppState], which owns the *data* of the
/// signed-in user. The router listens to this one to decide whether to show
/// the app shell or the login screen.
class AuthState extends ChangeNotifier {
  AuthState({required TokenStorage tokens, required AuthApi api})
      : _tokens = tokens,
        _api = api;

  final TokenStorage _tokens;
  final AuthApi _api;

  AuthStatus _status = AuthStatus.unknown;
  bool _busy = false;
  String? _error;

  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// True while a login/register round-trip is in flight.
  bool get busy => _busy;
  String? get error => _error;

  /// In mock mode there is no server to authenticate against, so the app
  /// starts already "signed in" and the auth screens are never reached.
  Future<void> restore() async {
    if (AppConfig.useMockData) {
      _status = AuthStatus.authenticated;
      notifyListeners();
      return;
    }
    await _tokens.load();
    _status = _tokens.hasSession ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) {
    return _run(() => _api.login(email: email, password: password));
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    AccountType accountType = AccountType.personal,
    String? companyName,
  }) {
    return _run(() => _api.register(
          name: name,
          email: email,
          phone: phone,
          password: password,
          accountType: accountType,
          companyName: companyName,
        ));
  }

  /// Deletes the current account after re-verifying the given password, then
  /// clears the local session so the router falls back to the login screen.
  /// Distinct from [logout] so callers can distinguish deliberate destruction
  /// from a plain sign-out (analytics, undo copy, etc.).
  Future<bool> deleteAccount({required String password}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _api.deleteAccount(password: password);
      await _tokens.clear();
      _status = AuthStatus.unauthenticated;
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Une erreur inattendue est survenue.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> _run(Future<({String access, String refresh})> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final tokens = await action();
      await _tokens.save(access: tokens.access, refresh: tokens.refresh);
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } catch (_) {
      _error = 'Une erreur inattendue est survenue.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _tokens.clear();
    _status = AuthStatus.unauthenticated;
    _error = null;
    notifyListeners();
  }

  /// Called by [ApiClient] when a refresh token is rejected mid-session.
  void onSessionExpired() {
    if (_status == AuthStatus.unauthenticated) return;
    _status = AuthStatus.unauthenticated;
    _error = 'Votre session a expiré. Reconnectez-vous.';
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
