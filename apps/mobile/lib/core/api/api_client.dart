import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

/// Thin JSON client over the Spring Boot API.
///
/// Mirrors the web app's `apiClient.ts` + `authorizedRequest.ts` pair: it
/// attaches the bearer token, and on a 401 it refreshes the access token
/// once and replays the request before giving up. Concurrent 401s share a
/// single refresh call so a screen firing seven parallel reads (as
/// [AppState.refresh] does) cannot stampede the refresh endpoint.
class ApiClient {
  ApiClient({required this.tokens, http.Client? httpClient, this.onSessionExpired})
      : _http = httpClient ?? http.Client();

  final TokenStorage tokens;
  final http.Client _http;

  /// Invoked when the refresh token is itself rejected — the session is over
  /// and the UI should return to the login screen.
  final void Function()? onSessionExpired;

  /// Which account requests act on.
  ///
  /// Sent as `X-Account-Id`; when it is null the server falls back to the
  /// caller's main account, which is what lets every screen written before
  /// sub-accounts existed keep working untouched.
  String? activeAccountId;

  Future<void>? _pendingRefresh;

  static const _timeout = Duration(seconds: 20);

  Uri _uri(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  Map<String, String> _headers({bool withAuth = true}) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = tokens.accessToken;
    if (withAuth && token != null) headers['Authorization'] = 'Bearer $token';
    final account = activeAccountId;
    if (withAuth && account != null) headers['X-Account-Id'] = account;
    return headers;
  }

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, {Object? body, bool withAuth = true}) =>
      _send('POST', path, body: body, withAuth: withAuth);

  Future<dynamic> patch(String path, {Object? body}) => _send('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Object? body}) => _send('DELETE', path, body: body);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    bool withAuth = true,
    bool isRetry = false,
  }) async {
    final response = await _raw(method, path, body: body, withAuth: withAuth);

    if (_looksUnauthenticated(response) && withAuth && !isRetry && tokens.refreshToken != null) {
      final refreshed = await _refreshOnce();
      if (refreshed) {
        return _send(method, path, body: body, withAuth: withAuth, isRetry: true);
      }
    }

    return _decode(response);
  }

  /// Whether a response means "your token is no good, try refreshing".
  ///
  /// 401 is the correct answer and what the backend sends now. A bare 403 is
  /// accepted too, because that is what Spring Security's default entry point
  /// returned before it was configured — and a client that only understood
  /// 401 left any session older than the access token stranded on an error
  /// screen, with a perfectly good refresh token sitting unused on the
  /// device. A genuine "authenticated but forbidden" 403 carries a body, so
  /// requiring an empty one keeps this from swallowing real permission errors.
  static bool _looksUnauthenticated(http.Response response) {
    if (response.statusCode == 401) return true;
    return response.statusCode == 403 && response.body.trim().isEmpty;
  }

  Future<http.Response> _raw(String method, String path, {Object? body, bool withAuth = true}) async {
    final uri = _uri(path);
    final headers = _headers(withAuth: withAuth);
    final encoded = body == null ? null : jsonEncode(body);

    try {
      final future = switch (method) {
        'GET' => _http.get(uri, headers: headers),
        'POST' => _http.post(uri, headers: headers, body: encoded),
        'PATCH' => _http.patch(uri, headers: headers, body: encoded),
        'DELETE' => _http.delete(uri, headers: headers, body: encoded),
        _ => throw ArgumentError('Méthode HTTP non supportée: $method'),
      };
      return await future.timeout(_timeout);
    } on TimeoutException {
      throw ApiException(0, 'Le serveur met trop de temps à répondre.');
    } catch (_) {
      throw ApiException(0, 'Impossible de joindre le serveur. Vérifiez votre connexion.');
    }
  }

  /// Refreshes the access token, coalescing concurrent callers onto one
  /// in-flight request. Returns false when the refresh token is dead.
  Future<bool> _refreshOnce() async {
    _pendingRefresh ??= _doRefresh().whenComplete(() => _pendingRefresh = null);
    await _pendingRefresh;
    return tokens.accessToken != null;
  }

  Future<void> _doRefresh() async {
    final refresh = tokens.refreshToken;
    if (refresh == null) return;
    final response = await _raw('POST', '/auth/token/refresh/', body: {'refresh': refresh}, withAuth: false);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = _decode(response);
      if (data is Map && data['access'] is String) {
        await tokens.saveAccess(data['access'] as String);
        return;
      }
    }
    await tokens.clear();
    onSessionExpired?.call();
  }

  dynamic _decode(http.Response response) {
    final body = response.body;
    dynamic data;
    if (body.isNotEmpty) {
      try {
        data = jsonDecode(body);
      } catch (_) {
        data = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    throw ApiException(response.statusCode, _errorMessage(data), data: data);
  }

  /// Unwraps the backend's two error shapes: `{"detail": "..."}` for business
  /// errors, and `{"field": ["msg", ...]}` for bean-validation failures.
  static String _errorMessage(dynamic data) {
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      for (final value in data.values) {
        if (value is List && value.isNotEmpty && value.first is String) return value.first as String;
        if (value is String && value.isNotEmpty) return value;
      }
    }
    return 'Une erreur est survenue.';
  }

  void close() => _http.close();
}
