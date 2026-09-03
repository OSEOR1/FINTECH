import '../mock/mock_data.dart';
import '../models/api_key.dart';
import '../models/contact.dart';
import '../models/invoice.dart';
import '../models/kyc_level.dart';
import '../models/operator.dart';
import '../models/quick_service.dart';
import '../models/team_member.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';
import 'app_repository.dart';
import '../../core/format/formatters.dart';

/// In-memory stand-in for the future backend. Mirrors the mutation logic of
/// apps/web/src/store/useAppStore.ts one-for-one so both clients behave the
/// same way against demo data.
class MockAppRepository implements AppRepository {
  UserProfile _user = MockData.initialUser();
  final List<Contact> _contacts = MockData.initialContacts();
  final List<AppTransaction> _transactions = MockData.initialTransactions();
  final List<Invoice> _invoices = MockData.initialInvoices();
  final List<ApiKey> _apiKeys = [];
  final List<TeamMember> _team = [];

  /// The sentinel the backend uses to mean "pay from the wallet balance".
  /// Keeping it in one place mirrors WalletService.WALLET_BALANCE_METHOD.
  static const _walletBalanceMethod = 'Solde easyExchange';

  @override
  Future<UserProfile> fetchUser() async => _user;

  @override
  Future<List<Contact>> fetchContacts() async => List.unmodifiable(_contacts);

  @override
  Future<List<AppTransaction>> fetchTransactions() async {
    final sorted = [..._transactions]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List.unmodifiable(sorted);
  }

  @override
  Future<List<Invoice>> fetchInvoices() async => List.unmodifiable(_invoices);

  @override
  Future<List<TelecomOperator>> fetchOperators() async => MockData.operators();

  @override
  Future<List<KycLevel>> fetchKycLevels() async => MockData.kycLevels();

  @override
  Future<List<QuickService>> fetchQuickServices() async => MockData.quickServices();

  @override
  Future<TransferResult> sendMoney({required Contact contact, required num amount, String? motif}) async {
    final total = amount + MockData.transferFee;
    final ref = Formatters.genRef('TRF');
    _user = _user.copyWith(balance: _user.balance - total);
    _transactions.insert(
      0,
      AppTransaction(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        kind: TransactionKind.transferOut,
        label: 'Transfert vers ${contact.name}',
        meta: (motif != null && motif.isNotEmpty) ? motif : "À l'instant",
        amount: -amount,
        status: TransactionStatus.valide,
        ref: ref,
        timestamp: DateTime.now(),
      ),
    );
    return (ref: ref, total: total);
  }

  @override
  Future<RechargeResult> recharge({required String method, required num amount}) async {
    final ref = Formatters.genRef(method.length >= 3 ? method.substring(0, 3).toUpperCase() : method.toUpperCase());
    _user = _user.copyWith(balance: _user.balance + amount);
    _transactions.insert(
      0,
      AppTransaction(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        kind: TransactionKind.recharge,
        label: 'Recharge $method',
        meta: "À l'instant",
        amount: amount,
        status: TransactionStatus.valide,
        ref: ref,
        timestamp: DateTime.now(),
      ),
    );
    return (ref: ref);
  }

  @override
  Future<WithdrawResult> withdraw({required String method, required num amount}) async {
    const fee = MockData.withdrawalFee;
    final total = amount + fee;
    final ref = Formatters.genRef('WDR');
    _user = _user.copyWith(balance: _user.balance - total);
    _transactions.insert(
      0,
      AppTransaction(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        kind: TransactionKind.withdrawal,
        label: 'Retrait vers $method',
        meta: "À l'instant",
        amount: -amount,
        status: TransactionStatus.valide,
        ref: ref,
        timestamp: DateTime.now(),
      ),
    );
    return (ref: ref, total: total);
  }

  @override
  Future<ActionResult?> payInvoice(String invoiceId, {String? method}) async {
    final index = _invoices.indexWhere((i) => i.id == invoiceId);
    if (index == -1) return null;
    final invoice = _invoices[index];
    if (invoice.status == InvoiceStatus.paid) return null;

    final paymentMethod = (method == null || method.trim().isEmpty) ? _walletBalanceMethod : method.trim();
    final fromWallet = paymentMethod.toLowerCase() == _walletBalanceMethod.toLowerCase();

    final ref = Formatters.genRef(
      invoice.provider.length >= 4 ? invoice.provider.substring(0, 4).toUpperCase() : invoice.provider.toUpperCase(),
    );
    _invoices[index] = invoice.copyWith(status: InvoiceStatus.paid);
    if (fromWallet) {
      // External-method payments leave the balance alone, mirroring WalletService.
      _user = _user.copyWith(balance: _user.balance - invoice.amount);
    }
    _transactions.insert(
      0,
      AppTransaction(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        kind: TransactionKind.bill,
        label: invoice.label,
        meta: fromWallet ? "À l'instant" : 'Payé via $paymentMethod',
        amount: -invoice.amount,
        status: TransactionStatus.paye,
        ref: ref,
        timestamp: DateTime.now(),
      ),
    );
    return (ref: ref);
  }

  @override
  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required String dueDate,
  }) async {
    final resolvedLabel = (label == null || label.trim().isEmpty)
        ? 'Facture $provider — $category'
        : label.trim();
    final invoice = Invoice(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      provider: provider,
      category: category,
      label: resolvedLabel,
      amount: amount,
      dueDate: dueDate,
      status: InvoiceStatus.due,
      ref: Formatters.genRef(
        provider.length >= 4 ? provider.substring(0, 4).toUpperCase() : provider.toUpperCase(),
      ),
      colorKey: 'amber',
    );
    _invoices.insert(0, invoice);
    return invoice;
  }

  @override
  Future<ActionResult?> buyPlan(String operatorId, String planId) async {
    final plan = MockData.findPlan(operatorId, planId);
    if (plan == null) return null;
    final ref = Formatters.genRef('CRD');
    _user = _user.copyWith(balance: _user.balance - plan.price);
    _transactions.insert(
      0,
      AppTransaction(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        kind: TransactionKind.credit,
        label: plan.label,
        meta: "À l'instant",
        amount: -plan.price,
        status: TransactionStatus.valide,
        ref: ref,
        timestamp: DateTime.now(),
      ),
    );
    return (ref: ref);
  }

  @override
  Future<UserProfile> toggleSecurity(String key) async {
    switch (key) {
      case 'pinEnabled':
        _user = _user.copyWith(pinEnabled: !_user.pinEnabled);
      case 'twoFaEnabled':
        _user = _user.copyWith(twoFaEnabled: !_user.twoFaEnabled);
      case 'notificationsEnabled':
        _user = _user.copyWith(notificationsEnabled: !_user.notificationsEnabled);
    }
    return _user;
  }

  @override
  Future<UserProfile> updateProfile({String? name, String? email, String? phone, String? language}) async {
    _user = _user.copyWith(name: name, email: email, phone: phone, language: language);
    return _user;
  }

  // --- API keys ------------------------------------------------------------

  @override
  Future<List<ApiKey>> fetchApiKeys() async => List.unmodifiable(_apiKeys);

  @override
  Future<ApiKeyCreated> createApiKey({required String label}) async {
    // Random-looking value so the reveal card actually shows something plausible.
    final ts = DateTime.now().microsecondsSinceEpoch;
    final value = 'ex_live_${ts.toRadixString(36).padLeft(24, '0').substring(0, 24)}';
    final id = ts.toString();
    _apiKeys.insert(
      0,
      ApiKey(
        id: id,
        label: label,
        masked: 'ex_live_••••••••••••${value.substring(value.length - 4)}',
        active: true,
        createdAt: DateTime.now(),
      ),
    );
    return ApiKeyCreated(id: id, label: label, value: value, createdAt: DateTime.now());
  }

  @override
  Future<void> revokeApiKey(String id) async {
    _apiKeys.removeWhere((k) => k.id == id);
  }

  // --- Team ----------------------------------------------------------------

  @override
  Future<List<TeamMember>> fetchTeamMembers() async => List.unmodifiable(_team);

  @override
  Future<TeamMember> inviteTeamMember({
    required String name,
    required String email,
    required String role,
  }) async {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final member = TeamMember(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      email: email,
      role: role,
      initials: initials.isEmpty ? '?' : initials,
      status: TeamMemberStatus.invited,
      createdAt: DateTime.now(),
    );
    _team.insert(0, member);
    return member;
  }

  @override
  Future<void> removeTeamMember(String id) async {
    _team.removeWhere((m) => m.id == id);
  }

  @override
  Future<Contact> addContact({required String name, required String phone}) async {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final contact = Contact(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      phone: phone,
      accountRef: 'Nouveau contact',
      initials: initials.isEmpty ? '?' : initials,
    );
    _contacts.insert(0, contact);
    return contact;
  }
}
