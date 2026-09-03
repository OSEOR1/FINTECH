import '../../core/api/api_client.dart';

/// The three unauthenticated endpoints exposed by `AuthController`.
class AuthApi {
  AuthApi(this._client);

  final ApiClient _client;

  /// POST /auth/token/ — returns the access/refresh pair.
  Future<({String access, String refresh})> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.post(
      '/auth/token/',
      body: {'email': email, 'password': password},
      withAuth: false,
    ) as Map<String, dynamic>;
    return (access: '${json['access']}', refresh: '${json['refresh']}');
  }

  /// POST /auth/register/ — creates the account and returns a ready-to-use
  /// token pair, so registering signs the user straight in.
  Future<({String access, String refresh})> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final json = await _client.post(
      '/auth/register/',
      body: {'name': name, 'email': email, 'phone': phone, 'password': password},
      withAuth: false,
    ) as Map<String, dynamic>;
    return (access: '${json['access']}', refresh: '${json['refresh']}');
  }
}
