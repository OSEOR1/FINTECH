import 'package:flutter/foundation.dart';

import '../data/models/contact.dart';
import '../data/models/invoice.dart';
import '../data/models/kyc_level.dart';
import '../data/models/operator.dart';
import '../data/models/quick_service.dart';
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

  int get dueInvoiceCount => invoices.where((i) => i.status == InvoiceStatus.due).length;

  Future<void> init() async {
    loading = true;
    notifyListeners();
    await _refreshAll();
    loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    await _refreshAll();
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

  Future<ActionResult?> payInvoice(String invoiceId) async {
    final result = await _repository.payInvoice(invoiceId);
    if (result != null) {
      await _refreshAll();
      notifyListeners();
    }
    return result;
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
