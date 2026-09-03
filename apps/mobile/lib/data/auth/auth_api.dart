import '../../core/api/api_client.dart';
import '../models/user_profile.dart';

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
  ///
  /// [companyName] is required when [accountType] is [AccountType.business]
  /// (enforced server-side; validated locally too so the round-trip is short).
  Future<({String access, String refresh})> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    AccountType accountType = AccountType.personal,
    String? companyName,
  }) async {
    final json = await _client.post(
      '/auth/register/',
      body: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'account_type': accountType == AccountType.business ? 'business' : 'personal',
        // Sent only when relevant — the server treats the field as optional
        // for personal accounts.
        if (accountType == AccountType.business) 'company_name': companyName,
      },
      withAuth: false,
    ) as Map<String, dynamic>;
    return (access: '${json['access']}', refresh: '${json['refresh']}');
  }

  /// DELETE /auth/me/ — permanently drops the account after re-verifying
  /// the current password. The caller is responsible for clearing the
  /// session afterwards (this endpoint returns 204 No Content).
  Future<void> deleteAccount({required String password}) async {
    await _client.delete('/auth/me/', body: {'password': password});
  }
}
