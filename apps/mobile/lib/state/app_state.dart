import 'package:flutter/foundation.dart';

import '../core/api/api_exception.dart';
import '../data/models/account.dart';
import '../data/models/api_key.dart';
import '../data/models/contact.dart';
import '../data/models/invoice.dart';
import '../data/models/kyc_level.dart';
import '../data/models/operator.dart';
import '../data/models/quick_service.dart';
import '../data/models/team_member.dart';
import '../data/models/transaction.dart';
import '../data/models/user_profile.dart';
import '../data/models/wallet_config.dart';
import '../data/repository/app_repository.dart';

/// Observable snapshot of the backend.
///
/// UI widgets only ever talk to [AppState] — never to [AppRepository]
/// directly — so a screen never needs to know which account it is looking
/// at, or that accounts exist at all.
class AppState extends ChangeNotifier {
  AppState(this._repository, {void Function(String? accountId)? onActiveAccountChanged})
      : _onActiveAccountChanged = onActiveAccountChanged;

  final AppRepository _repository;

  /// Lets the API client learn which account to address. Kept as a callback
  /// rather than a direct dependency so [AppState] stays testable against a
  /// repository that has no HTTP client behind it.
  final void Function(String? accountId)? _onActiveAccountChanged;

  UserProfile? user;
  List<Account> accounts = [];
  List<Contact> contacts = [];
  List<AppTransaction> transactions = [];
  List<Invoice> invoices = [];
  List<TelecomOperator> operators = [];
  List<KycLevel> kycLevels = [];
  List<QuickService> quickServices = [];

  /// Fees and daily caps, served rather than hardcoded. Falls back to the
  /// server's current defaults until the first fetch lands.
  WalletConfig config = WalletConfig.fallback;

  /// Whether the user has chosen a transaction PIN. Null until known.
  bool? pinSet;

  bool loading = true;

  /// Set when the initial snapshot could not be fetched (backend down, no
  /// network, expired session). The bootstrap screen offers a retry rather
  /// than dropping the user into an empty dashboard.
  String? loadError;

  // --- Accounts ------------------------------------------------------------

  /// Which account the app is currently acting as. Null means "the main
  /// one", which is also what the server assumes when the header is absent.
  String? _activeAccountId;

  String? get activeAccountId => _activeAccountId;

  Account? get activeAccount {
    if (accounts.isEmpty) return null;
    final id = _activeAccountId;
    if (id == null) return mainAccount;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    // The active account was closed out from under us — fall back rather
    // than leaving the app pointed at something that no longer exists.
    return mainAccount;
  }

  Account? get mainAccount {
    for (final a in accounts) {
      if (a.isMain) return a;
    }
    return accounts.isEmpty ? null : accounts.first;
  }

  /// The accounts a user switches *between* — jars are not profiles, they
  /// are envelopes inside one.
  List<Account> get switchableAccounts => accounts.where((a) => !a.isJar).toList();

  List<Account> get jars => accounts.where((a) => a.isJar).toList();

  bool get hasJars => jars.isNotEmpty;

  /// Everything the user owns, across every pocket. Used for the header
  /// total; individual screens show [activeAccount]'s balance instead.
  num get totalBalance => accounts.fold<num>(0, (sum, a) => sum + a.balance);

  /// The balance screens should spend from.
  num get spendableBalance => activeAccount?.balance ?? user?.balance ?? 0;

  bool get isViewingSubAccount => activeAccount != null && !activeAccount!.isMain;

  Future<void> setActiveAccount(String? accountId) async {
    if (_activeAccountId == accountId) return;
    _activeAccountId = accountId;
    _onActiveAccountChanged?.call(accountId);
    notifyListeners();
    await refresh();
  }

  int get dueInvoiceCount => invoices.where((i) => i.status == InvoiceStatus.due).length;

  int get overdueInvoiceCount => invoices.where((i) => i.overdue).length;

  // --- Lifecycle -----------------------------------------------------------

  Future<void> init() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      await _refreshAll();
    } on ApiException catch (e) {
      loadError = e.message;
    } catch (_) {
      loadError = 'Impossible de charger vos données.';
    }
    loading = false;
    notifyListeners();
  }

  /// Set when a pull-to-refresh fails. Unlike [loadError] this never blanks
  /// the screen — the last good snapshot stays on display and the app just
  /// reports that it could not update. Read once via [consumeRefreshError].
  String? _refreshError;

  /// Returns the pending refresh error (if any) and clears it, so a single
  /// failure is reported once rather than on every rebuild.
  String? consumeRefreshError() {
    final error = _refreshError;
    _refreshError = null;
    return error;
  }

  /// Never throws: it is wired directly to every `RefreshIndicator`, and an
  /// unhandled rejection there leaves the spinner stuck.
  Future<void> refresh() async {
    try {
      await _refreshAll();
    } on ApiException catch (e) {
      _refreshError = e.message;
    } catch (_) {
      _refreshError = 'Actualisation impossible.';
    }
    notifyListeners();
  }

  /// Drops every trace of the signed-in user (called on logout and on
  /// session expiry) so the next account never sees the previous one's data.
  void reset() {
    user = null;
    accounts = [];
    contacts = [];
    transactions = [];
    invoices = [];
    operators = [];
    kycLevels = [];
    quickServices = [];
    apiKeys = [];
    teamMembers = [];
    config = WalletConfig.fallback;
    pinSet = null;
    _activeAccountId = null;
    _onActiveAccountChanged?.call(null);
    loading = true;
    loadError = null;
    notifyListeners();
  }

  Future<void> _refreshAll() async {
    final results = await Future.wait([
      _repository.fetchUser(),
      _repository.fetchAccounts(),
      _repository.fetchContacts(),
      _repository.fetchTransactions(),
      _repository.fetchInvoices(),
      _repository.fetchOperators(),
      _repository.fetchKycLevels(),
      _repository.fetchQuickServices(),
      _repository.fetchConfig(),
      _repository.hasPin(),
    ]);
    user = results[0] as UserProfile;
    accounts = results[1] as List<Account>;
    contacts = results[2] as List<Contact>;
    transactions = results[3] as List<AppTransaction>;
    invoices = results[4] as List<Invoice>;
    operators = results[5] as List<TelecomOperator>;
    kycLevels = results[6] as List<KycLevel>;
    quickServices = results[7] as List<QuickService>;
    config = results[8] as WalletConfig;
    pinSet = results[9] as bool;
  }

  /// Re-reads the snapshot after a mutation that already succeeded.
  ///
  /// Deliberately swallows its own failure. A transfer that went through and
  /// then hit a flaky network on the follow-up read is a *successful*
  /// transfer — rethrowing here used to surface it to the confirm sheet as
  /// "Opération impossible", and the user would send the money twice.
  Future<void> _refreshAfterMutation() async {
    try {
      await _refreshAll();
    } on ApiException catch (e) {
      _refreshError = e.message;
    } catch (_) {
      _refreshError = 'Actualisation impossible.';
    }
    notifyListeners();
  }

  // --- Money ---------------------------------------------------------------

  Future<TransferResult> sendMoney({
    required Contact contact,
    required num amount,
    String? motif,
    required String pin,
  }) async {
    final result = await _repository.sendMoney(contact: contact, amount: amount, motif: motif, pin: pin);
    await _refreshAfterMutation();
    return result;
  }

  Future<RechargeResult> recharge({
    required String method,
    required num amount,
    required String pin,
  }) async {
    final result = await _repository.recharge(method: method, amount: amount, pin: pin);
    await _refreshAfterMutation();
    return result;
  }

  Future<WithdrawResult> withdraw({
    required String method,
    required num amount,
    required String pin,
  }) async {
    final result = await _repository.withdraw(method: method, amount: amount, pin: pin);
    await _refreshAfterMutation();
    return result;
  }

  Future<ActionResult?> payInvoice(String invoiceId, {String? method, String? pin}) async {
    final result = await _repository.payInvoice(invoiceId, method: method, pin: pin);
    if (result != null) await _refreshAfterMutation();
    return result;
  }

  Future<ActionResult?> buyPlan(String operatorId, String planId, {required String pin}) async {
    final result = await _repository.buyPlan(operatorId, planId, pin: pin);
    if (result != null) await _refreshAfterMutation();
    return result;
  }

  // --- Accounts and jars ---------------------------------------------------

  Future<Account> createAccount({
    required AccountKind kind,
    required String label,
    num? targetAmount,
    String? colorKey,
    String? iconKey,
  }) async {
    final account = await _repository.createAccount(
      kind: kind,
      label: label,
      targetAmount: targetAmount,
      colorKey: colorKey,
      iconKey: iconKey,
    );
    await _refreshAfterMutation();
    return account;
  }

  Future<void> renameAccount(String id, String label) async {
    await _repository.updateAccount(id, label: label);
    await _refreshAfterMutation();
  }

  Future<void> setJarTarget(String id, num targetAmount) async {
    await _repository.updateAccount(id, targetAmount: targetAmount);
    await _refreshAfterMutation();
  }

  /// Closing sweeps any remaining balance to the main account first, so this
  /// can never strand money.
  Future<void> closeAccount(String id) async {
    await _repository.closeAccount(id);
    // Never leave the app pointed at something that no longer exists.
    if (_activeAccountId == id) {
      _activeAccountId = null;
      _onActiveAccountChanged?.call(null);
    }
    await _refreshAfterMutation();
  }

  Future<void> moveBetweenAccounts({
    required String fromAccountId,
    required String toAccountId,
    required num amount,
  }) async {
    await _repository.moveBetweenAccounts(
      fromAccountId: fromAccountId,
      toAccountId: toAccountId,
      amount: amount,
    );
    await _refreshAfterMutation();
  }

  // --- Invoices ------------------------------------------------------------

  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required DateTime dueOn,
    InvoiceDirection direction = InvoiceDirection.payable,
    InvoiceRecurrence recurrence = InvoiceRecurrence.none,
  }) async {
    final invoice = await _repository.createInvoice(
      provider: provider,
      category: category,
      label: label,
      amount: amount,
      dueOn: dueOn,
      direction: direction,
      recurrence: recurrence,
    );
    await _refreshAfterMutation();
    return invoice;
  }

  Future<void> updateInvoice(
    String id, {
    String? provider,
    String? category,
    String? label,
    num? amount,
    DateTime? dueOn,
    InvoiceRecurrence? recurrence,
  }) async {
    await _repository.updateInvoice(
      id,
      provider: provider,
      category: category,
      label: label,
      amount: amount,
      dueOn: dueOn,
      recurrence: recurrence,
    );
    await _refreshAfterMutation();
  }

  Future<void> deleteInvoice(String id) async {
    await _repository.deleteInvoice(id);
    await _refreshAfterMutation();
  }

  // --- Security ------------------------------------------------------------

  Future<void> setPin({required String password, required String pin}) async {
    await _repository.setPin(password: password, pin: pin);
    pinSet = true;
    notifyListeners();
  }

  // --- Business surface (API keys + team). Lazily loaded — most users are
  // personal accounts, so we don't fetch these in [_refreshAll].

  List<ApiKey> apiKeys = [];
  List<TeamMember> teamMembers = [];

  Future<void> loadBusinessData() async {
    if (user?.isBusiness != true) return;
    final results = await Future.wait([
      _repository.fetchApiKeys(),
      _repository.fetchTeamMembers(),
    ]);
    apiKeys = results[0] as List<ApiKey>;
    teamMembers = results[1] as List<TeamMember>;
    notifyListeners();
  }

  Future<ApiKeyCreated> createApiKey({required String label}) async {
    final created = await _repository.createApiKey(label: label);
    await loadBusinessData();
    return created;
  }

  Future<void> revokeApiKey(String id) async {
    await _repository.revokeApiKey(id);
    await loadBusinessData();
  }

  Future<TeamMember> inviteTeamMember({
    required String name,
    required String email,
    required String role,
  }) async {
    final member = await _repository.inviteTeamMember(name: name, email: email, role: role);
    await loadBusinessData();
    return member;
  }

  Future<void> removeTeamMember(String id) async {
    await _repository.removeTeamMember(id);
    await loadBusinessData();
  }

  // --- Profile -------------------------------------------------------------

  Future<Contact> addContact({required String name, required String phone}) async {
    final contact = await _repository.addContact(name: name, phone: phone);
    await _refreshAfterMutation();
    return contact;
  }

  Future<void> toggleSecurity(String key) async {
    user = await _repository.toggleSecurity(key);
    notifyListeners();
  }

  Future<void> updateProfile({String? name, String? email, String? phone, String? language}) async {
    user = await _repository.updateProfile(name: name, email: email, phone: phone, language: language);
    notifyListeners();
  }

  Contact? findContactByPhone(String phone) {
    final normalized = phone.replaceAll(' ', '');
    for (final c in contacts) {
      if (c.phone.replaceAll(' ', '') == normalized) return c;
    }
    return null;
  }
}
