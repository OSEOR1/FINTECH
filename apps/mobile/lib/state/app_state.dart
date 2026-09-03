import 'package:flutter/foundation.dart';

import '../core/api/api_exception.dart';
import '../data/models/api_key.dart';
import '../data/models/contact.dart';
import '../data/models/invoice.dart';
import '../data/models/kyc_level.dart';
import '../data/models/operator.dart';
import '../data/models/quick_service.dart';
import '../data/models/team_member.dart';
import '../data/models/transaction.dart';
import '../data/models/user_profile.dart';
import '../data/repository/app_repository.dart';

/// Observable snapshot of the backend, refreshed after every mutation.
///
/// UI widgets only ever talk to [AppState] — never to [AppRepository]
/// directly — so the day the repository starts hitting a real API instead
/// of in-memory data, no widget code needs to change.
class AppState extends ChangeNotifier {
  AppState(this._repository);

  final AppRepository _repository;

  UserProfile? user;
  List<Contact> contacts = [];
  List<AppTransaction> transactions = [];
  List<Invoice> invoices = [];
  List<TelecomOperator> operators = [];
  List<KycLevel> kycLevels = [];
  List<QuickService> quickServices = [];
  bool loading = true;

  /// Set when the initial snapshot could not be fetched (backend down, no
  /// network, expired session). The bootstrap screen offers a retry rather
  /// than dropping the user into an empty dashboard.
  String? loadError;

  int get dueInvoiceCount => invoices.where((i) => i.status == InvoiceStatus.due).length;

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

  /// Never throws: it is wired directly to four `RefreshIndicator`s, and an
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
    contacts = [];
    transactions = [];
    invoices = [];
    operators = [];
    kycLevels = [];
    quickServices = [];
    apiKeys = [];
    teamMembers = [];
    loading = true;
    loadError = null;
    notifyListeners();
  }

  Future<void> _refreshAll() async {
    final results = await Future.wait([
      _repository.fetchUser(),
      _repository.fetchContacts(),
      _repository.fetchTransactions(),
      _repository.fetchInvoices(),
      _repository.fetchOperators(),
      _repository.fetchKycLevels(),
      _repository.fetchQuickServices(),
    ]);
    user = results[0] as UserProfile;
    contacts = results[1] as List<Contact>;
    transactions = results[2] as List<AppTransaction>;
    invoices = results[3] as List<Invoice>;
    operators = results[4] as List<TelecomOperator>;
    kycLevels = results[5] as List<KycLevel>;
    quickServices = results[6] as List<QuickService>;
  }

  Future<TransferResult> sendMoney({required Contact contact, required num amount, String? motif}) async {
    final result = await _repository.sendMoney(contact: contact, amount: amount, motif: motif);
    await _refreshAll();
    notifyListeners();
    return result;
  }

  Future<RechargeResult> recharge({required String method, required num amount}) async {
    final result = await _repository.recharge(method: method, amount: amount);
    await _refreshAll();
    notifyListeners();
    return result;
  }

  Future<WithdrawResult> withdraw({required String method, required num amount}) async {
    final result = await _repository.withdraw(method: method, amount: amount);
    await _refreshAll();
    notifyListeners();
    return result;
  }

  Future<ActionResult?> payInvoice(String invoiceId, {String? method}) async {
    final result = await _repository.payInvoice(invoiceId, method: method);
    if (result != null) {
      await _refreshAll();
      notifyListeners();
    }
    return result;
  }

  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required String dueDate,
  }) async {
    final invoice = await _repository.createInvoice(
      provider: provider,
      category: category,
      label: label,
      amount: amount,
      dueDate: dueDate,
    );
    await _refreshAll();
    notifyListeners();
    return invoice;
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

  Future<ActionResult?> buyPlan(String operatorId, String planId) async {
    final result = await _repository.buyPlan(operatorId, planId);
    if (result != null) {
      await _refreshAll();
      notifyListeners();
    }
    return result;
  }

  Future<Contact> addContact({required String name, required String phone}) async {
    final contact = await _repository.addContact(name: name, phone: phone);
    await _refreshAll();
    notifyListeners();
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
