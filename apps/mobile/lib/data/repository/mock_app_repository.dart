import '../../core/format/formatters.dart';
import '../mock/mock_data.dart';
import '../models/account.dart';
import '../models/api_key.dart';
import '../models/contact.dart';
import '../models/invoice.dart';
import '../models/kyc_level.dart';
import '../models/operator.dart';
import '../models/quick_service.dart';
import '../models/team_member.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';
import '../models/wallet_config.dart';
import 'app_repository.dart';

/// In-memory stand-in for the backend, used when `USE_MOCK_DATA=true`.
///
/// It mirrors the server's *rules*, not just its shapes — fees land in the
/// ledger, external invoice payments move no money, moves between accounts
/// come in pairs. A mock that is more forgiving than production is a mock
/// that hides bugs until the demo.
class MockAppRepository implements AppRepository {
  MockAppRepository() {
    _accounts.add(Account(
      id: _main,
      kind: AccountKind.main,
      label: 'Compte principal',
      accountNumber: _user.accountNumber,
      balance: _user.balance,
      targetAmount: null,
      colorKey: 'brand',
      iconKey: 'wallet',
      archived: false,
    ));
  }

  static const _main = 'acc-main';

  UserProfile _user = MockData.initialUser();
  final List<Account> _accounts = [];
  final List<Contact> _contacts = MockData.initialContacts();
  final List<AppTransaction> _transactions = MockData.initialTransactions();
  final List<Invoice> _invoices = MockData.initialInvoices();
  final List<ApiKey> _apiKeys = [];
  final List<TeamMember> _team = [];

  String? _pin;

  /// The sentinel the backend uses to mean "pay from the balance".
  /// Keeping it in one place mirrors WalletService.WALLET_BALANCE_METHOD.
  static const _walletBalanceMethod = 'Solde easyExchange';
  static const _jarMethodPrefix = 'Caisse — ';

  // --- Helpers -------------------------------------------------------------

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Account _account(String id) => _accounts.firstWhere((a) => a.id == id);

  int _indexOf(String id) => _accounts.indexWhere((a) => a.id == id);

  void _adjust(String accountId, num delta) {
    final i = _indexOf(accountId);
    if (i == -1) return;
    _accounts[i] = _accounts[i].copyWith(balance: _accounts[i].balance + delta);
    _syncUserBalance();
  }

  /// The profile's balance is the sum of the pockets, exactly as the server
  /// computes it — never an independent number that can drift.
  void _syncUserBalance() {
    _user = _user.copyWith(balance: _accounts.fold<num>(0, (sum, a) => sum + a.balance));
  }

  void _record({
    required String accountId,
    required TransactionKind kind,
    required String label,
    String meta = '',
    required num amount,
    required TransactionStatus status,
    required String ref,
    String? counterAccountId,
  }) {
    _transactions.insert(
      0,
      AppTransaction(
        id: _newId(),
        accountId: accountId,
        counterAccountId: counterAccountId,
        kind: kind,
        label: label,
        meta: meta,
        amount: amount,
        status: status,
        ref: ref,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Fees are their own ledger row here too, so the mock's history sums to
  /// the mock's balance — the invariant the real backend now holds.
  void _chargeFee(String accountId, num fee, String label, String parentRef) {
    if (fee <= 0) return;
    _adjust(accountId, -fee);
    _record(
      accountId: accountId,
      kind: TransactionKind.fee,
      label: label,
      meta: 'Réf. $parentRef',
      amount: -fee,
      status: TransactionStatus.valide,
      ref: '$parentRef-FEE',
    );
  }

  // --- Reads ---------------------------------------------------------------

  @override
  Future<UserProfile> fetchUser() async => _user;

  @override
  Future<List<Account>> fetchAccounts() async =>
      List.unmodifiable(_accounts.where((a) => !a.archived));

  @override
  Future<WalletConfig> fetchConfig() async => WalletConfig.fallback;

  @override
  Future<bool> hasPin() async => _pin != null;

  @override
  Future<void> setPin({required String password, required String pin}) async => _pin = pin;

  @override
  Future<List<Contact>> fetchContacts() async => List.unmodifiable(_contacts);

  @override
  Future<List<AppTransaction>> fetchTransactions() async {
    // Internal moves are hidden by default, like the API's default scope.
    final visible = _transactions.where((t) => t.kind != TransactionKind.move).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List.unmodifiable(visible);
  }

  @override
  Future<List<Invoice>> fetchInvoices() async => List.unmodifiable(_invoices);

  @override
  Future<List<TelecomOperator>> fetchOperators() async => MockData.operators();

  @override
  Future<List<KycLevel>> fetchKycLevels() async => MockData.kycLevels();

  @override
  Future<List<QuickService>> fetchQuickServices() async => MockData.quickServices();

  // --- Accounts and jars ---------------------------------------------------

  @override
  Future<Account> createAccount({
    required AccountKind kind,
    required String label,
    num? targetAmount,
    String? colorKey,
    String? iconKey,
  }) async {
    final account = Account(
      id: _newId(),
      kind: kind,
      label: label,
      // A jar has no number: nothing outside the app can pay into one.
      accountNumber: kind.isAddressable ? 'EX-2026-${_newId().substring(10)}' : null,
      balance: 0,
      targetAmount: targetAmount,
      colorKey: colorKey ?? (kind == AccountKind.jar ? 'emerald' : 'indigo'),
      iconKey: iconKey ?? (kind == AccountKind.jar ? 'savings' : 'wallet'),
      archived: false,
    );
    _accounts.add(account);
    return account;
  }

  @override
  Future<Account> updateAccount(String id, {String? label, num? targetAmount}) async {
    final i = _indexOf(id);
    _accounts[i] = _accounts[i].copyWith(label: label, targetAmount: targetAmount);
    return _accounts[i];
  }

  @override
  Future<List<Account>> closeAccount(String id) async {
    final i = _indexOf(id);
    if (i == -1) return fetchAccounts();
    final closing = _accounts[i];
    // Sweep first: closing must never strand money.
    if (closing.balance > 0) {
      await moveBetweenAccounts(fromAccountId: id, toAccountId: _main, amount: closing.balance);
    }
    final j = _indexOf(id);
    _accounts[j] = Account(
      id: closing.id,
      kind: closing.kind,
      label: closing.label,
      accountNumber: closing.accountNumber,
      balance: 0,
      targetAmount: closing.targetAmount,
      colorKey: closing.colorKey,
      iconKey: closing.iconKey,
      archived: true,
    );
    return fetchAccounts();
  }

  @override
  Future<List<Account>> moveBetweenAccounts({
    required String fromAccountId,
    required String toAccountId,
    required num amount,
  }) async {
    final ref = Formatters.genRef('MOV');
    final from = _account(fromAccountId);
    final to = _account(toAccountId);
    _adjust(fromAccountId, -amount);
    _adjust(toAccountId, amount);
    final label = '${from.label} → ${to.label}';
    _record(
      accountId: fromAccountId,
      counterAccountId: toAccountId,
      kind: TransactionKind.move,
      label: label,
      amount: -amount,
      status: TransactionStatus.valide,
      ref: ref,
    );
    _record(
      accountId: toAccountId,
      counterAccountId: fromAccountId,
      kind: TransactionKind.move,
      label: label,
      amount: amount,
      status: TransactionStatus.valide,
      ref: '$ref-IN',
    );
    return fetchAccounts();
  }

  // --- Money ---------------------------------------------------------------

  @override
  Future<TransferResult> sendMoney({
    required Contact contact,
    required num amount,
    String? motif,
    required String pin,
  }) async {
    const fee = MockData.transferFee;
    final total = amount + fee;
    final ref = Formatters.genRef('TRF');
    _adjust(_main, -amount);
    _record(
      accountId: _main,
      kind: TransactionKind.transferOut,
      label: 'Transfert vers ${contact.name}',
      meta: motif ?? '',
      amount: -amount,
      status: TransactionStatus.valide,
      ref: ref,
    );
    _chargeFee(_main, fee, 'Frais de transfert', ref);
    return (ref: ref, total: total);
  }

  @override
  Future<RechargeResult> recharge({
    required String method,
    required num amount,
    required String pin,
  }) async {
    final ref = Formatters.genRef(
      method.length >= 3 ? method.substring(0, 3).toUpperCase() : method.toUpperCase(),
    );
    _adjust(_main, amount);
    _record(
      accountId: _main,
      kind: TransactionKind.recharge,
      label: 'Recharge $method',
      meta: method,
      amount: amount,
      status: TransactionStatus.valide,
      ref: ref,
    );
    return (ref: ref);
  }

  @override
  Future<WithdrawResult> withdraw({
    required String method,
    required num amount,
    required String pin,
  }) async {
    const fee = MockData.withdrawalFee;
    final total = amount + fee;
    final ref = Formatters.genRef('WDR');
    _adjust(_main, -amount);
    _record(
      accountId: _main,
      kind: TransactionKind.withdrawal,
      label: 'Retrait vers $method',
      meta: method,
      amount: -amount,
      status: TransactionStatus.valide,
      ref: ref,
    );
    _chargeFee(_main, fee, 'Frais de retrait', ref);
    return (ref: ref, total: total);
  }

  @override
  Future<ActionResult?> payInvoice(String invoiceId, {String? method, String? pin}) async {
    final index = _invoices.indexWhere((i) => i.id == invoiceId);
    if (index == -1) return null;
    final invoice = _invoices[index];
    if (invoice.status == InvoiceStatus.paid) return null;

    final paymentMethod = (method == null || method.trim().isEmpty)
        ? _walletBalanceMethod
        : method.trim();
    final source = _fundingAccountFor(paymentMethod);

    final ref = Formatters.genRef(_refPrefix(invoice.provider));
    if (source != null) {
      _adjust(source, -invoice.amount);
      _record(
        accountId: source,
        kind: TransactionKind.bill,
        label: invoice.label,
        meta: source == _main ? paymentMethod : 'Payé depuis « ${_account(source).label} »',
        amount: -invoice.amount,
        status: TransactionStatus.paye,
        ref: ref,
      );
    } else {
      // Settled outside easyExchange: the bill is paid, but none of our
      // money moved, so the ledger row is worth zero.
      _record(
        accountId: _main,
        kind: TransactionKind.bill,
        label: invoice.label,
        meta: 'Réglée hors easyExchange · $paymentMethod',
        amount: 0,
        status: TransactionStatus.paye,
        ref: ref,
      );
    }
    _invoices[index] = invoice.copyWith(status: InvoiceStatus.paid);
    return (ref: ref);
  }

  /// Which balance a method draws on, or null when it is external.
  String? _fundingAccountFor(String method) {
    if (method.toLowerCase() == _walletBalanceMethod.toLowerCase()) return _main;
    if (method.startsWith(_jarMethodPrefix)) {
      final label = method.substring(_jarMethodPrefix.length).trim();
      for (final a in _accounts) {
        if (a.isJar && a.label.toLowerCase() == label.toLowerCase()) return a.id;
      }
    }
    return null;
  }

  static String _refPrefix(String provider) {
    final cleaned = provider.trim();
    if (cleaned.isEmpty) return 'INV';
    return (cleaned.length >= 4 ? cleaned.substring(0, 4) : cleaned).toUpperCase();
  }

  @override
  Future<ActionResult?> buyPlan(String operatorId, String planId, {required String pin}) async {
    final plan = MockData.findPlan(operatorId, planId);
    if (plan == null) return null;
    final ref = Formatters.genRef('CRD');
    _adjust(_main, -plan.price);
    _record(
      accountId: _main,
      kind: TransactionKind.credit,
      label: plan.label,
      meta: plan.detail,
      amount: -plan.price,
      status: TransactionStatus.valide,
      ref: ref,
    );
    return (ref: ref);
  }

  // --- Invoices ------------------------------------------------------------

  @override
  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required DateTime dueOn,
    InvoiceDirection direction = InvoiceDirection.payable,
    InvoiceRecurrence recurrence = InvoiceRecurrence.none,
  }) async {
    final resolvedLabel =
        (label == null || label.trim().isEmpty) ? 'Facture $provider — $category' : label.trim();
    final today = DateTime.now();
    final invoice = Invoice(
      id: _newId(),
      provider: provider,
      category: category,
      label: resolvedLabel,
      amount: amount,
      dueOn: dueOn,
      status: InvoiceStatus.due,
      direction: direction,
      recurrence: recurrence,
      overdue: dueOn.isBefore(DateTime(today.year, today.month, today.day)),
      settledExternally: false,
      paidAt: null,
      paidMethod: null,
      paidRef: null,
      ref: Formatters.genRef(_refPrefix(provider)),
      colorKey: 'amber',
    );
    _invoices.insert(0, invoice);
    return invoice;
  }

  @override
  Future<Invoice> updateInvoice(
    String id, {
    String? provider,
    String? category,
    String? label,
    num? amount,
    DateTime? dueOn,
    InvoiceRecurrence? recurrence,
  }) async {
    final i = _invoices.indexWhere((inv) => inv.id == id);
    final old = _invoices[i];
    final today = DateTime.now();
    final due = dueOn ?? old.dueOn;
    _invoices[i] = Invoice(
      id: old.id,
      provider: provider ?? old.provider,
      category: category ?? old.category,
      label: label ?? old.label,
      amount: amount ?? old.amount,
      dueOn: due,
      status: old.status,
      direction: old.direction,
      recurrence: recurrence ?? old.recurrence,
      overdue: due != null && due.isBefore(DateTime(today.year, today.month, today.day)),
      settledExternally: old.settledExternally,
      paidAt: old.paidAt,
      paidMethod: old.paidMethod,
      paidRef: old.paidRef,
      ref: old.ref,
      colorKey: old.colorKey,
    );
    return _invoices[i];
  }

  @override
  Future<void> deleteInvoice(String id) async => _invoices.removeWhere((i) => i.id == id);

  // --- Profile -------------------------------------------------------------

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

  @override
  Future<Contact> addContact({required String name, required String phone}) async {
    final contact = Contact(
      id: _newId(),
      name: name,
      phone: phone,
      accountRef: 'Nouveau contact',
      initials: _initials(name),
    );
    _contacts.insert(0, contact);
    return contact;
  }

  static String _initials(String name) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return initials.isEmpty ? '?' : initials;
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
  Future<void> revokeApiKey(String id) async => _apiKeys.removeWhere((k) => k.id == id);

  // --- Team ----------------------------------------------------------------

  @override
  Future<List<TeamMember>> fetchTeamMembers() async => List.unmodifiable(_team);

  @override
  Future<TeamMember> inviteTeamMember({
    required String name,
    required String email,
    required String role,
  }) async {
    final member = TeamMember(
      id: _newId(),
      name: name,
      email: email,
      role: role,
      initials: _initials(name),
      status: TeamMemberStatus.invited,
      createdAt: DateTime.now(),
    );
    _team.insert(0, member);
    return member;
  }

  @override
  Future<void> removeTeamMember(String id) async => _team.removeWhere((m) => m.id == id);
}
