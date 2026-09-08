import 'dart:convert';

import 'package:easyexchange_mobile/core/api/api_client.dart';
import 'package:easyexchange_mobile/core/api/api_exception.dart';
import 'package:easyexchange_mobile/core/api/token_storage.dart';
import 'package:easyexchange_mobile/data/models/contact.dart';
import 'package:easyexchange_mobile/data/models/invoice.dart';
import 'package:easyexchange_mobile/data/models/team_member.dart';
import 'package:easyexchange_mobile/data/models/transaction.dart';
import 'package:easyexchange_mobile/data/models/user_profile.dart';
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
      // account_type absent -> falls back to personal, matching AccountType.fromWire.
      expect(user.accountType, AccountType.personal);
      expect(user.companyName, isNull);
    });

    test('maps a business account with its company name', () async {
      final (repo, _) = await _repo((_) async => _json({
            'id': 2,
            'name': 'Ama Sena',
            'initials': 'AS',
            'email': 'ama@kapi.tg',
            'phone': '+22890111111',
            'account_number': 'EX-2026-000456',
            'level_label': 'Niveau basique',
            'kyc_level': 1,
            'balance': '0.00',
            'verified': false,
            'pin_enabled': true,
            'two_fa_enabled': true,
            'notifications_enabled': true,
            'language': 'Français',
            'account_type': 'business',
            'company_name': 'Kapi Consult SARL',
          }));

      final user = await repo.fetchUser();

      expect(user.accountType, AccountType.business);
      expect(user.isBusiness, isTrue);
      expect(user.companyName, 'Kapi Consult SARL');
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
        pin: '8317',
      );

      final body = jsonDecode(seen.single.body) as Map<String, dynamic>;
      expect(body['amount'], '15000');
      // The PIN travels with the request and is judged by the server. It
      // used to be compared against a constant on the device instead.
      expect(body['pin'], '8317');
      expect(result.total, 15250.00);
    });

    test('pay-invoice omits the body when no method is chosen (wallet default)', () async {
      final (repo, seen) = await _repo((_) async => _json({'ref': 'CEET-1'}));

      await repo.payInvoice('42');

      // With no method the request must not send a JSON body — the server
      // treats a missing body as "Solde easyExchange" and that's the exact
      // wire-compatible path we relied on before multi-method support.
      expect(seen.single.body, isEmpty);
    });

    test('pay-invoice forwards the chosen external method as {method}', () async {
      final (repo, seen) = await _repo((_) async => _json({'ref': 'CEET-2'}));

      await repo.payInvoice('42', method: 'Flooz Moov');

      expect(jsonDecode(seen.single.body), {'method': 'Flooz Moov'});
    });

    test('create-invoice sends the required fields plus an optional label', () async {
      final (repo, seen) = await _repo((_) async => _json({
            'id': 9,
            'provider': 'CEET',
            'category': 'Électricité',
            'label': 'Facture CEET — mars',
            'amount': '12500.00',
            'due_on': '2026-03-31',
            'status': 'due',
            'direction': 'payable',
            'recurrence': 'none',
            'overdue': false,
            'settled_externally': false,
            'ref': 'CEET-9',
            'color_key': 'amber',
          }));

      final invoice = await repo.createInvoice(
        provider: 'CEET',
        category: 'Électricité',
        label: 'Facture CEET — mars',
        amount: 12500,
        dueOn: DateTime(2026, 3, 31),
      );

      final body = jsonDecode(seen.single.body) as Map<String, dynamic>;
      expect(body, {
        'provider': 'CEET',
        'category': 'Électricité',
        'label': 'Facture CEET — mars',
        'amount': '12500',
        // Zero-padded ISO: "2026-3-31" would be rejected by LocalDate.parse.
        'due_date': '2026-03-31',
        'direction': 'payable',
        'recurrence': 'none',
      });
      expect(invoice.status, InvoiceStatus.due);
    });

    test('create-invoice drops the label when it is omitted', () async {
      final (repo, seen) = await _repo((_) async => _json({
            'id': 10,
            'provider': 'CEET',
            'category': 'Électricité',
            'label': 'Facture CEET — Électricité',
            'amount': '5000.00',
            'due_on': '2026-04-01',
            'status': 'due',
            'direction': 'payable',
            'recurrence': 'none',
            'overdue': false,
            'settled_externally': false,
            'ref': 'CEET-10',
            'color_key': 'amber',
          }));

      await repo.createInvoice(
        provider: 'CEET',
        category: 'Électricité',
        amount: 5000,
        dueOn: DateTime(2026, 4, 1),
      );

      final body = jsonDecode(seen.single.body) as Map<String, dynamic>;
      expect(body.containsKey('label'), isFalse);
    });
  });

  group('business surface', () {
    test('create-api-key returns the plaintext value from the reveal payload', () async {
      final (repo, _) = await _repo((_) async => _json({
            'id': 7,
            'label': 'Boutique en ligne',
            'value': 'abcd1234ef5678gh90ijklmnopqrstuv',
            'created_at': '2026-09-01T12:00:00Z',
          }));

      final created = await repo.createApiKey(label: 'Boutique en ligne');

      expect(created.label, 'Boutique en ligne');
      expect(created.value, 'abcd1234ef5678gh90ijklmnopqrstuv');
    });

    test('list-api-keys returns the masked form only', () async {
      final (repo, _) = await _repo((_) async => _json([
            {
              'id': 7,
              'label': 'Boutique en ligne',
              'masked': 'ex_live_••••••••••••abcd',
              'active': true,
              'created_at': '2026-09-01T12:00:00Z',
            }
          ]));

      final key = (await repo.fetchApiKeys()).single;

      expect(key.masked, startsWith('ex_live_'));
      expect(key.active, isTrue);
    });

    test('invite-team-member maps back to a TeamMember', () async {
      final (repo, seen) = await _repo((_) async => _json({
            'id': 3,
            'name': 'Ama Sena',
            'email': 'ama@kapi.tg',
            'role': 'Comptable',
            'initials': 'AS',
            'status': 'invited',
            'created_at': '2026-09-01T12:00:00Z',
          }));

      final member = await repo.inviteTeamMember(
        name: 'Ama Sena',
        email: 'ama@kapi.tg',
        role: 'Comptable',
      );

      expect(jsonDecode(seen.single.body), {
        'name': 'Ama Sena',
        'email': 'ama@kapi.tg',
        'role': 'Comptable',
      });
      expect(member.status, TeamMemberStatus.invited);
      expect(member.initials, 'AS');
    });
  });

  group('error handling', () {
    test('surfaces the backend "detail" message', () async {
      final (repo, _) = await _repo((_) async => _json({'detail': 'Solde insuffisant.'}, status: 400));

      expect(
        () => repo.recharge(method: 'Flooz', amount: 100, pin: '8317'),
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
