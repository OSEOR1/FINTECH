import 'dart:convert';

import 'package:easyexchange_mobile/core/api/api_client.dart';
import 'package:easyexchange_mobile/core/api/api_exception.dart';
import 'package:easyexchange_mobile/core/api/token_storage.dart';
import 'package:easyexchange_mobile/data/models/contact.dart';
import 'package:easyexchange_mobile/data/models/invoice.dart';
import 'package:easyexchange_mobile/data/models/transaction.dart';
import 'package:easyexchange_mobile/data/repository/api_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds a repository whose HTTP layer is replaced by [handler].
///
/// The payloads below are copied from the shapes the Spring DTOs actually
/// serialise (Jackson SNAKE_CASE + `Money.format` fixed-scale strings), so
/// these tests fail if either side of that contract drifts.
Future<(ApiAppRepository, List<http.Request>)> _repo(
  Future<http.Response> Function(http.Request request) handler, {
  String? refreshToken,
}) async {
  SharedPreferences.setMockInitialValues({
    'ee_access_token': 'access-token',
    if (refreshToken != null) 'ee_refresh_token': refreshToken,
  });
  final tokens = TokenStorage();
  await tokens.load();

  final seen = <http.Request>[];
  final client = ApiClient(
    tokens: tokens,
    httpClient: MockClient((request) {
      seen.add(request);
      return handler(request);
    }),
  );
  return (ApiAppRepository(client), seen);
}

http.Response _json(Object body, {int status = 200}) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('mapping', () {
    test('maps a user, parsing the fixed-scale balance string', () async {
      final (repo, _) = await _repo((_) async => _json({
            'id': 1,
            'name': 'Afi Koami',
            'initials': 'AK',
            'email': 'afi@easyexchange.tg',
            'phone': '+22890000000',
            'account_number': 'EX-2026-000123',
            'level_label': 'Niveau basique',
            'kyc_level': 1,
            'balance': '245800.00',
            'verified': true,
            'pin_enabled': true,
            'two_fa_enabled': false,
            'notifications_enabled': true,
            'language': 'Français',
          }));

      final user = await repo.fetchUser();

      expect(user.name, 'Afi Koami');
      expect(user.accountNumber, 'EX-2026-000123');
      expect(user.balance, 245800.00);
      expect(user.twoFaEnabled, isFalse);
    });

    test('maps transaction kind, status and negative amounts', () async {
      final (repo, _) = await _repo((_) async => _json([
            {
              'id': 7,
              'kind': 'transfer_out',
              'label': 'Transfert vers Koffi M.',
              'meta': 'Hier, 17h30',
              'amount': '-15000.00',
              'status': 'valide',
              'ref': 'TRF-20260607-40021',
              'created_at': '2026-06-07T17:30:00Z',
            }
          ]));

      final tx = (await repo.fetchTransactions()).single;

      expect(tx.kind, TransactionKind.transferOut);
      expect(tx.status, TransactionStatus.valide);
      expect(tx.amount, -15000.00);
      expect(tx.timestamp.toUtc(), DateTime.utc(2026, 6, 7, 17, 30));
    });

    // Invoice.Status serialises as "due"/"paid" and does NOT reuse
    // Transaction.Status's "paye" — mapping against the wrong vocabulary
    // silently leaves settled invoices showing as outstanding.
    test('maps invoice status from the due/paid vocabulary', () async {
      Map<String, dynamic> invoice(String status) => {
            'id': 3,
            'provider': 'CEET',
            'category': 'Électricité',
            'label': 'Facture CEET',
            'amount': '12500.00',
            'due_date': '2026-06-08',
            'status': status,
            'ref': 'CEET-1',
            'color_key': 'amber',
          };

      final (paidRepo, _) = await _repo((_) async => _json([invoice('paid')]));
      expect((await paidRepo.fetchInvoices()).single.status, InvoiceStatus.paid);

      final (dueRepo, _) = await _repo((_) async => _json([invoice('due')]));
      expect((await dueRepo.fetchInvoices()).single.status, InvoiceStatus.due);
    });

    test('keys operators by slug, not by numeric id', () async {
      final (repo, _) = await _repo((_) async => _json([
            {
              'id': 42,
              'slug': 'togocel',
              'name': 'Togocel — Crédit & forfaits',
              'color_key': 'indigo',
              'plans': [
                {'id': 9, 'label': 'Forfait Internet 5 Go', 'price': '3000.00', 'detail': 'Valable 30 jours'}
              ],
            }
          ]));

      final op = (await repo.fetchOperators()).single;

      expect(op.id, 'togocel');
      expect(op.plans.single.price, 3000.00);
    });
  });

  group('request shaping', () {
    test('translates camelCase security keys to the snake_case the API accepts', () async {
      final (repo, seen) = await _repo((_) async => _json({
            'id': 1,
            'name': 'Afi',
            'initials': 'A',
            'email': 'a@b.tg',
            'phone': '1',
            'account_number': 'EX-1',
            'level_label': 'x',
            'kyc_level': 1,
            'balance': '0.00',
            'verified': false,
            'pin_enabled': false,
            'two_fa_enabled': true,
            'notifications_enabled': true,
            'language': 'Français',
          }));

      await repo.toggleSecurity('twoFaEnabled');

      // UserService.toggleSecurity rejects anything but the column names.
      expect(jsonDecode(seen.single.body), {'key': 'two_fa_enabled'});
    });

    test('sends amounts as strings, matching the BigDecimal parser', () async {
      final (repo, seen) = await _repo((_) async => _json({'ref': 'TRF-1', 'total': '15250.00'}));

      final result = await repo.sendMoney(
        contact: const Contact(id: '1', name: 'Koffi', phone: '+22891112233', accountRef: 'x', initials: 'K'),
        amount: 15000,
        motif: 'Loyer',
      );

      expect(jsonDecode(seen.single.body)['amount'], '15000');
      expect(result.total, 15250.00);
    });
  });

  group('error handling', () {
    test('surfaces the backend "detail" message', () async {
      final (repo, _) = await _repo((_) async => _json({'detail': 'Solde insuffisant.'}, status: 400));

      expect(
        () => repo.recharge(method: 'Flooz', amount: 100),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Solde insuffisant.')),
      );
    });

    test('surfaces the first message of a field-validation error', () async {
      final (repo, _) = await _repo(
        (_) async => _json({
          'password': ['Le mot de passe doit contenir au moins 8 caractères.']
        }, status: 400),
      );

      expect(
        () => repo.fetchUser(),
        throwsA(isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Le mot de passe doit contenir au moins 8 caractères.',
        )),
      );
    });

    test('reports an unreachable server rather than leaking the socket error', () async {
      final (repo, _) = await _repo((_) async => throw const SocketFailure());

      expect(
        () => repo.fetchUser(),
        throwsA(isA<ApiException>().having((e) => e.isNetworkFailure, 'isNetworkFailure', isTrue)),
      );
    });

    test('refreshes the access token once on 401, then replays the request', () async {
      var calls = 0;
      final (repo, seen) = await _repo(
        refreshToken: 'refresh-token',
        (request) async {
          calls++;
          if (request.url.path.endsWith('/auth/token/refresh/')) {
            return _json({'access': 'fresh-access-token'});
          }
          // First protected call is rejected; the replay succeeds.
          if (calls == 1) return _json({'detail': 'Token invalide ou expiré.'}, status: 401);
          return _json(<String, dynamic>{'id': 1, 'name': 'Afi', 'initials': 'A', 'email': 'a@b.tg',
            'phone': '1', 'account_number': 'EX-1', 'level_label': 'x', 'kyc_level': 1, 'balance': '10.00',
            'verified': true, 'pin_enabled': true, 'two_fa_enabled': true, 'notifications_enabled': true,
            'language': 'Français'});
        },
      );

      final user = await repo.fetchUser();

      expect(user.balance, 10.00);
      expect(seen.map((r) => r.url.path).toList(), [
        endsWith('/auth/me/'),
        endsWith('/auth/token/refresh/'),
        endsWith('/auth/me/'),
      ]);
      // The replay must carry the new token, not the stale one.
      expect(seen.last.headers['Authorization'], 'Bearer fresh-access-token');
    });
  });
}

/// Stand-in for the transport failures `http` throws when nothing is listening.
class SocketFailure implements Exception {
  const SocketFailure();
}
