import 'dart:io';

import 'package:easyexchange_mobile/core/api/api_client.dart';
import 'package:easyexchange_mobile/core/api/api_exception.dart';
import 'package:easyexchange_mobile/core/api/token_storage.dart';
import 'package:easyexchange_mobile/core/config/app_config.dart';
import 'package:easyexchange_mobile/data/auth/auth_api.dart';
import 'package:easyexchange_mobile/data/models/account.dart';
import 'package:easyexchange_mobile/data/models/invoice.dart';
import 'package:easyexchange_mobile/data/models/transaction.dart';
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
    app = AppState(
      ApiAppRepository(client),
      onActiveAccountChanged: (id) => client.activeAccountId = id,
    );

    // Registration enforces unique email *and* phone, so each run gets its own.
    final stamp = DateTime.now().microsecondsSinceEpoch;
    email = 'e2e.$stamp@easyexchange.tg';
  });

  /// Every money operation needs a PIN now, so the fixture sets one. It
  /// deliberately isn't 1234 — the server rejects sequences and repeats.
  const pin = '8317';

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
    await app.setPin(password: 'motdepasse123', pin: pin);
  }

  /// ISO date helper — the API takes the deadline as AAAA-MM-JJ.
  DateTime inDays(int days) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + days);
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
    // …but it does get a main account to hold that zero.
    expect(app.accounts, hasLength(1));
    expect(app.accounts.single.isMain, isTrue);
    expect(app.accounts.single.accountNumber, startsWith('EX-'));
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

    final result = await app.recharge(method: 'Flooz', amount: 50000, pin: pin);

    expect(result.ref, startsWith('FLO-'));
    expect(app.user!.balance, 50000);
    expect(app.transactions, hasLength(1));
    // The subtitle must never be a relative time: it used to be persisted as
    // "À l'instant" and froze there for the life of the row.
    expect(app.transactions.single.meta, isNot(contains("instant")));
  });

  test('a money operation without a PIN is refused', () async {
    await registerAndLoad();

    await expectLater(
      app.recharge(method: 'Flooz', amount: 10000, pin: ''),
      throwsA(isA<ApiException>()),
    );
  });

  test('the daily deposit cap is a running total, not a per-transaction check', () async {
    await registerAndLoad();
    // KYC level 1 allows 50 000 a day. Two 30 000 deposits must not both pass
    // just because neither exceeds the ceiling on its own.
    await app.recharge(method: 'Flooz', amount: 30000, pin: pin);

    await expectLater(
      app.recharge(method: 'Flooz', amount: 30000, pin: pin),
      throwsA(isA<ApiException>()
          .having((e) => e.message, 'message', contains('Plafond'))),
    );
    expect(app.user!.balance, 30000);
  });

  test('transfer debits amount plus the 250 F fee and creates the contact', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000, pin: pin);
    final before = app.user!.balance;

    final contact = await app.addContact(name: 'Koffi E2E', phone: '+22899887766');
    final result = await app.sendMoney(
      contact: contact,
      amount: 15000,
      motif: 'Loyer',
      pin: pin,
    );

    expect(result.total, 15250);
    expect(app.user!.balance, before - 15250);
    expect(app.contacts.map((c) => c.phone), contains('+22899887766'));

    // The fee is its own ledger row. Without it the transaction list would
    // sum to 250 F more than the balance, which is what it used to do.
    final fee = app.transactions.where((t) => t.kind == TransactionKind.fee);
    expect(fee, hasLength(1));
    expect(fee.single.amount, -250);
  });

  test('the ledger reconciles with the balance, fees included', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 40000, pin: pin);
    final contact = await app.addContact(name: 'Reconcile', phone: '+22890010203');
    await app.sendMoney(contact: contact, amount: 5000, pin: pin);
    await app.withdraw(method: 'Flooz', amount: 2000, pin: pin);

    final ledger = app.transactions.fold<num>(0, (sum, t) => sum + t.amount);
    final accounts = app.accounts.fold<num>(0, (sum, a) => sum + a.balance);

    expect(ledger, accounts);
    expect(ledger, app.user!.balance);
  });

  test('paying an invoice from the wallet marks it paid and debits the balance', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000, pin: pin);

    // Since seed invoices are gone we create one ourselves before paying it.
    final invoice = await app.createInvoice(
      provider: 'CEET',
      category: 'Électricité',
      amount: 12500,
      dueOn: inDays(20),
    );
    final before = app.user!.balance;

    final result = await app.payInvoice(invoice.id, pin: pin);

    expect(result, isNotNull);
    expect(app.user!.balance, before - invoice.amount);
    expect(app.invoices.firstWhere((i) => i.id == invoice.id).status, InvoiceStatus.paid);
  });

  test('paying an invoice with an external method leaves the balance untouched', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000, pin: pin);

    final invoice = await app.createInvoice(
      provider: 'CEET',
      category: 'Électricité',
      amount: 12500,
      dueOn: inDays(20),
    );
    final before = app.user!.balance;

    await app.payInvoice(invoice.id, method: 'Flooz Moov');

    expect(app.user!.balance, before);
    final settled = app.invoices.firstWhere((i) => i.id == invoice.id);
    expect(settled.status, InvoiceStatus.paid);
    expect(settled.settledExternally, isTrue);

    // The audit trail records that it happened, tagged with the method — but
    // for ZERO. Writing the full amount here was the old behaviour, and it
    // put a debit on the ledger that never touched the balance.
    final tx = app.transactions.firstWhere((t) => t.label == invoice.label);
    expect(tx.meta, contains('Flooz Moov'));
    expect(tx.amount, 0);
  });

  test('an overdue invoice is flagged, and a monthly one regenerates on payment', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 40000, pin: pin);

    final invoice = await app.createInvoice(
      provider: 'CEET',
      category: 'Électricité',
      amount: 9000,
      dueOn: inDays(-3),
      recurrence: InvoiceRecurrence.monthly,
    );
    expect(invoice.overdue, isTrue);

    await app.payInvoice(invoice.id, pin: pin);

    // The paid one, plus next month's, already queued.
    final ceet = app.invoices.where((i) => i.provider == 'CEET').toList();
    expect(ceet, hasLength(2));
    expect(ceet.where((i) => i.status == InvoiceStatus.due), hasLength(1));
  });

  test('a jar holds money inside the account and can pay a bill directly', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 40000, pin: pin);

    final jar = await app.createAccount(
      kind: AccountKind.jar,
      label: 'Loyer',
      targetAmount: 100000,
    );
    // A jar is not addressable — nothing outside easyExchange can pay into it.
    expect(jar.accountNumber, isNull);

    await app.moveBetweenAccounts(
      fromAccountId: app.mainAccount!.id,
      toAccountId: jar.id,
      amount: 25000,
    );
    // Moving money between your own pockets is not spending: the total is
    // unchanged and the history hides the pair.
    expect(app.user!.balance, 40000);
    expect(app.transactions.where((t) => t.kind == TransactionKind.move), isEmpty);
    expect(app.jars.single.balance, 25000);

    final invoice = await app.createInvoice(
      provider: 'Bailleur',
      category: 'Loyer',
      amount: 10000,
      dueOn: inDays(5),
    );
    await app.payInvoice(invoice.id, method: 'Caisse — Loyer', pin: pin);

    // The jar paid, not the main account.
    expect(app.jars.single.balance, 15000);
    expect(app.mainAccount!.balance, 15000);
  });

  test('closing a sub-account sweeps its balance back rather than stranding it', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 30000, pin: pin);

    final sub = await app.createAccount(kind: AccountKind.sub, label: 'Boutique');
    expect(sub.accountNumber, startsWith('EX-'));

    await app.moveBetweenAccounts(
      fromAccountId: app.mainAccount!.id,
      toAccountId: sub.id,
      amount: 12000,
    );
    await app.closeAccount(sub.id);

    expect(app.accounts.map((a) => a.id), isNot(contains(sub.id)));
    expect(app.mainAccount!.balance, 30000);
    expect(app.user!.balance, 30000);
  });

  test('buying a credit plan debits its price', () async {
    await registerAndLoad();
    await app.recharge(method: 'Flooz', amount: 50000, pin: pin);

    final operator = app.operators.first;
    final plan = operator.plans.first;
    final before = app.user!.balance;

    final result = await app.buyPlan(operator.id, plan.id, pin: pin);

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
      () => app.withdraw(method: 'Flooz', amount: 99999999, pin: pin),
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
