import 'package:shared_preferences/shared_preferences.dart';

/// Persists the JWT pair between launches.
///
/// Mirrors the web app's `tokenStorage.ts` (localStorage) so both clients
/// speak about the same two tokens.
class TokenStorage {
  static const _accessKey = 'ee_access_token';
  static const _refreshKey = 'ee_refresh_token';

  String? _access;
  String? _refresh;

  /// Cached in memory so the hot path (attaching the header to every
  /// request) never awaits disk.
  String? get accessToken => _access;
  String? get refreshToken => _refresh;
  bool get hasSession => _refresh != null;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _access = prefs.getString(_accessKey);
    _refresh = prefs.getString(_refreshKey);
  }

  Future<void> save({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, access);
    await prefs.setString(_refreshKey, refresh);
  }

  Future<void> saveAccess(String access) async {
    _access = access;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, access);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
  }
}
