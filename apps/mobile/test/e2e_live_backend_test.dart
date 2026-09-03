import 'dart:io';

import 'package:easyexchange_mobile/core/api/api_client.dart';
import 'package:easyexchange_mobile/core/api/api_exception.dart';
import 'package:easyexchange_mobile/core/api/token_storage.dart';
import 'package:easyexchange_mobile/core/config/app_config.dart';
import 'package:easyexchange_mobile/data/auth/auth_api.dart';
import 'package:easyexchange_mobile/data/models/invoice.dart';
import 'package:easyexchange_mobile/data/models/user_profile.dart';
import 'package:easyexchange_mobile/data/repository/api_app_repository.dart';
import 'package:easyexchange_mobile/state/app_state.dart';
import 'package:easyexchange_mobile/state/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end pass against a *running* Spring Boot backend and a real
/// PostgreSQL database — no mocks anywhere in this file.
///
///   1. start PostgreSQL and create the `easyexchange` database
///   2. cd apps/backend-spring && ./mvnw spring-boot:run
///   3. cd apps/mobile && flutter test --dart-define=E2E=true
///
/// Skipped unless E2E is defined, so the default `flutter test` run (and CI)
/// stays hermetic.
const _e2eEnabled = bool.fromEnvironment('E2E');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApiClient client;
  late AuthState auth;
  late AppState app;
  late String email;

  group('live backend', () {
  setUpAll(() async {
    // TestWidgetsFlutterBinding installs an HttpOverrides that answers every
    // real request with an empty 400 (it exists to stub image loading).
    // Clearing it is what lets this suite reach the actual backend.
    HttpOverrides.global = null;

    final reachable = await _isBackendUp();
    if (!reachable) {
      fail('Backend unreachable at ${AppConfig.apiBaseUrl} — start it before running the e2e tag.');
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final tokens = TokenStorage();
    await tokens.load();

    late final AuthState created;
    client = ApiClient(tokens: tokens, onSessionExpired: () => created.onSessionExpired());
    created = AuthState(tokens: tokens, api: AuthApi(client));
    auth = created;
    app = AppState(ApiAppRepository(client));

    // Registration enforces unique email *and* phone, so each run gets its own.
    final stamp = DateTime.now().microsecondsSinceEpoch;
    email = 'e2e.$stamp@easyexchange.tg';
  });

  Future<void> registerAndLoad() async {
    final ok = await auth.register(
      name: 'Test E2E',
      email: email,
      phone: '+2289${DateTime.now().microsecondsSinceEpoch % 10000000}',
      password: 'motdepasse123',
    );
    expect(ok, isTrue, reason: auth.error ?? 'registration failed');
    await app.init();
    expect(app.loadError, isNull);
  }

  test('registers, loads the full snapshot, and defaults to a personal account', () async {
    await registerAndLoad();

    expect(auth.isAuthenticated, isTrue);
    expect(app.user, isNotNull);
    expect(app.user!.name, 'Test E2E');
    expect(app.user!.accountNumber, startsWith('EX-'));
    expect(app.user!.accountType, AccountType.personal);
    // DemoDataSeeder was removed; a fresh account starts empty.
    expect(app.user!.balance, 0);
    expect(app.contacts, isEmpty);
    expect(app.transactions, isEmpty);
    expect(app.invoices, isEmpty);
    // Catalogue data (operators, KYC levels) is still seeded on startup.
    expect(app.operators, isNotEmpty);
    expect(app.kycLevels, hasLength(3));
    expect(app.operators.map((o) => o.id), contains('togocel'));
  });

  test('recharge credits the balance and prepends a transaction', () async {
    await registerAndLoad();
    // Fresh accounts start at 0 and have no transactions since DemoDataSeeder was removed.
    expect(app.user!.balance, 0);
    expect(app.transactions, isEmpty);

    final result = await app.recharge(method: 'Flooz', amount: 50000);

    expect(result.ref, startsWith('FLO-'));
    expect(app.user!.balance, 50000);
    expect(app.transactions, hasLength(1));
  });

  test('transfer debits amount plus the 250 F fee and creates the contact', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000);
    final before = app.user!.balance;

    final contact = await app.addContact(name: 'Koffi E2E', phone: '+22899887766');
    final result = await app.sendMoney(contact: contact, amount: 15000, motif: 'Loyer');

    expect(result.total, 15250);
    expect(app.user!.balance, before - 15250);
    expect(app.contacts.map((c) => c.phone), contains('+22899887766'));
  });

  test('paying an invoice from the wallet marks it paid and debits the balance', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000);

    // Since seed invoices are gone we create one ourselves before paying it.
    final invoice = await app.createInvoice(
      provider: 'CEET',
      category: 'Électricité',
      amount: 12500,
      dueDate: '2026-04-30',
    );
    final before = app.user!.balance;

    final result = await app.payInvoice(invoice.id);

    expect(result, isNotNull);
    expect(app.user!.balance, before - invoice.amount);
    expect(app.invoices.firstWhere((i) => i.id == invoice.id).status, InvoiceStatus.paid);
  });

  test('paying an invoice with an external method leaves the balance untouched', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000);

    final invoice = await app.createInvoice(
      provider: 'CEET',
      category: 'Électricité',
      amount: 12500,
      dueDate: '2026-04-30',
    );
    final before = app.user!.balance;

    await app.payInvoice(invoice.id, method: 'Flooz Moov');

    expect(app.user!.balance, before);
    expect(app.invoices.firstWhere((i) => i.id == invoice.id).status, InvoiceStatus.paid);
    // The audit trail still records the payment, tagged with the method used.
    final tx = app.transactions.firstWhere((t) => t.label == invoice.label);
    expect(tx.meta, contains('Flooz Moov'));
  });

  test('buying a credit plan debits its price', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000);

    final operator = app.operators.first;
    final plan = operator.plans.first;
    final before = app.user!.balance;

    final result = await app.buyPlan(operator.id, plan.id);

    expect(result!.ref, startsWith('CRD-'));
    expect(app.user!.balance, before - plan.price);
  });

  test('toggleSecurity reaches the API with the key it accepts', () async {
    await registerAndLoad();
    final before = app.user!.twoFaEnabled;

    // Would fail with "Champ non modifiable." if the repository forwarded the
    // UI's camelCase key unchanged.
    await app.toggleSecurity('twoFaEnabled');

    expect(app.user!.twoFaEnabled, !before);
  });

  test('updateProfile persists across a reload', () async {
    await registerAndLoad();

    await app.updateProfile(name: 'Afi Renommée');
    await app.refresh();

    expect(app.user!.name, 'Afi Renommée');
  });

  test('an overdrawn withdrawal surfaces the backend message', () async {
    await registerAndLoad();

    expect(
      () => app.withdraw(method: 'Flooz', amount: 99999999),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Solde insuffisant.')),
    );
  });

  test('bad credentials are reported, not thrown', () async {
    final ok = await auth.login(email: 'nobody@easyexchange.tg', password: 'wrongpassword');

    expect(ok, isFalse);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.error, isNotNull);
  });

  test('an expired access token is refreshed transparently mid-session', () async {
    await registerAndLoad();

    // Simulate the access token expiring while the refresh token stays valid.
    final tokens = TokenStorage();
    await tokens.load();
    await tokens.saveAccess('${tokens.accessToken}corrupted');

    // Reads keep working: the 401 triggers one refresh, then the replay.
    await app.refresh();

    expect(app.user, isNotNull);
    expect(app.loadError, isNull);
  });

  test('business registration stores the company name', () async {
    final ok = await auth.register(
      name: 'Ama Sena',
      email: email,
      phone: '+2289${DateTime.now().microsecondsSinceEpoch % 10000000}',
      password: 'motdepasse123',
      accountType: AccountType.business,
      companyName: 'Kapi Consult SARL',
    );
    expect(ok, isTrue, reason: auth.error ?? 'registration failed');
    await app.init();

    expect(app.user!.accountType, AccountType.business);
    expect(app.user!.companyName, 'Kapi Consult SARL');
  });

  test('business surface: create-list-revoke API key round-trip', () async {
    final ok = await auth.register(
      name: 'Ama Sena',
      email: email,
      phone: '+2289${DateTime.now().microsecondsSinceEpoch % 10000000}',
      password: 'motdepasse123',
      accountType: AccountType.business,
      companyName: 'Kapi Consult SARL',
    );
    expect(ok, isTrue);
    await app.init();

    final created = await app.createApiKey(label: 'POS caisse Lomé');
    expect(created.value, isNotEmpty);
    expect(app.apiKeys.map((k) => k.label), contains('POS caisse Lomé'));
    expect(app.apiKeys.single.masked, startsWith('ex_live_'));

    await app.revokeApiKey(created.id);
    expect(app.apiKeys, isEmpty);
  });

  test('business surface: invite and remove a team member', () async {
    final ok = await auth.register(
      name: 'Ama Sena',
      email: email,
      phone: '+2289${DateTime.now().microsecondsSinceEpoch % 10000000}',
      password: 'motdepasse123',
      accountType: AccountType.business,
      companyName: 'Kapi Consult SARL',
    );
    expect(ok, isTrue);
    await app.init();

    final member = await app.inviteTeamMember(
      name: 'Koffi Mensah',
      email: 'koffi.${DateTime.now().microsecondsSinceEpoch}@kapi.tg',
      role: 'Caissier',
    );
    expect(app.teamMembers, hasLength(1));

    await app.removeTeamMember(member.id);
    expect(app.teamMembers, isEmpty);
  });

  test('delete-account with the wrong password is refused', () async {
    await registerAndLoad();

    final ok = await auth.deleteAccount(password: 'mauvais');

    expect(ok, isFalse);
    expect(auth.isAuthenticated, isTrue);
    expect(auth.error, isNotNull);
  });

  test('delete-account with the right password clears the session', () async {
    await registerAndLoad();

    final ok = await auth.deleteAccount(password: 'motdepasse123');

    expect(ok, isTrue);
    expect(auth.isAuthenticated, isFalse);
  });
  }, skip: _e2eEnabled ? null : 'live backend suite — run with --dart-define=E2E=true');
}

Future<bool> _isBackendUp() async {
  final uri = Uri.parse('${AppConfig.apiBaseUrl}/auth/me/');
  try {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    final request = await client.getUrl(uri);
    final response = await request.close();
    await response.drain<void>();
    client.close();
    // 401/403 is a healthy server refusing an anonymous call.
    return true;
  } catch (_) {
    return false;
  }
}
