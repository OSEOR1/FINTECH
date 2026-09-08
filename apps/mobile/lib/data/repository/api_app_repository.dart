import '../../core/api/api_client.dart';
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

/// [AppRepository] backed by the Spring Boot API.
///
/// The backend serialises with Jackson's SNAKE_CASE strategy and renders
/// money as fixed-scale strings ("25000.00"), so every mapper below reads
/// snake_case keys and parses amounts with [_num].
class ApiAppRepository implements AppRepository {
  ApiAppRepository(this._client);

  final ApiClient _client;

  // --- Parsing helpers -----------------------------------------------------

  static num _num(dynamic value) {
    if (value is num) return value;
    return num.tryParse('${value ?? ''}') ?? 0;
  }

  static String _str(dynamic value) => value?.toString() ?? '';

  /// Null-preserving: an absent amount is not the same as zero.
  static num? _numOrNull(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return num.tryParse(text);
  }

  static String? _strOrNull(dynamic value) {
    final text = value?.toString();
    return text == null || text.isEmpty ? null : text;
  }

  static DateTime? _dateOrNull(dynamic value) {
    final text = _strOrNull(value);
    if (text == null) return null;
    return DateTime.tryParse(text)?.toLocal();
  }

  static List<Map<String, dynamic>> _list(dynamic value) =>
      (value as List? ?? const []).cast<Map<String, dynamic>>();

  // --- Mappers -------------------------------------------------------------

  static UserProfile _user(Map<String, dynamic> json) => UserProfile(
        name: _str(json['name']),
        initials: _str(json['initials']),
        phone: _str(json['phone']),
        email: _str(json['email']),
        accountNumber: _str(json['account_number']),
        levelLabel: _str(json['level_label']),
        balance: _num(json['balance']),
        verified: json['verified'] == true,
        pinEnabled: json['pin_enabled'] == true,
        twoFaEnabled: json['two_fa_enabled'] == true,
        notificationsEnabled: json['notifications_enabled'] == true,
        language: _str(json['language']),
        // Anything other than "business" (missing, null, "personal", garbage)
        // falls back to personal — mirrors AccountType.fromWire on the server.
        accountType: _str(json['account_type']) == 'business' ? AccountType.business : AccountType.personal,
        companyName: json['company_name'] as String?,
      );

  static const _accountKinds = <String, AccountKind>{
    'main': AccountKind.main,
    'sub': AccountKind.sub,
    'jar': AccountKind.jar,
  };

  static Account _account(Map<String, dynamic> json) => Account(
        id: _str(json['id']),
        kind: _accountKinds[_str(json['kind'])] ?? AccountKind.main,
        label: _str(json['label']),
        accountNumber: _strOrNull(json['account_number']),
        balance: _num(json['balance']),
        targetAmount: _numOrNull(json['target_amount']),
        colorKey: _str(json['color_key']),
        iconKey: _str(json['icon_key']),
        archived: json['archived'] == true,
      );

  static Contact _contact(Map<String, dynamic> json) => Contact(
        id: _str(json['id']),
        name: _str(json['name']),
        phone: _str(json['phone']),
        accountRef: _str(json['account_ref']),
        initials: _str(json['initials']),
      );

  static const _kinds = <String, TransactionKind>{
    'recharge': TransactionKind.recharge,
    'transfer_out': TransactionKind.transferOut,
    'transfer_in': TransactionKind.transferIn,
    'bill': TransactionKind.bill,
    'withdrawal': TransactionKind.withdrawal,
    'credit': TransactionKind.credit,
    'fee': TransactionKind.fee,
    'move': TransactionKind.move,
  };

  static const _statuses = <String, TransactionStatus>{
    'valide': TransactionStatus.valide,
    'en_cours': TransactionStatus.enCours,
    'suspect': TransactionStatus.suspect,
    'paye': TransactionStatus.paye,
    'echoue': TransactionStatus.echoue,
  };

  static AppTransaction _transaction(Map<String, dynamic> json) => AppTransaction(
        id: _str(json['id']),
        accountId: _strOrNull(json['account_id']),
        counterAccountId: _strOrNull(json['counter_account_id']),
        kind: _kinds[_str(json['kind'])] ?? TransactionKind.recharge,
        label: _str(json['label']),
        meta: _str(json['meta']),
        amount: _num(json['amount']),
        status: _statuses[_str(json['status'])] ?? TransactionStatus.valide,
        ref: _str(json['ref']),
        timestamp: DateTime.tryParse(_str(json['created_at']))?.toLocal() ?? DateTime.now(),
      );

  static const _invoiceDirections = <String, InvoiceDirection>{
    'payable': InvoiceDirection.payable,
    'receivable': InvoiceDirection.receivable,
  };

  static const _invoiceRecurrences = <String, InvoiceRecurrence>{
    'none': InvoiceRecurrence.none,
    'weekly': InvoiceRecurrence.weekly,
    'monthly': InvoiceRecurrence.monthly,
    'quarterly': InvoiceRecurrence.quarterly,
    'yearly': InvoiceRecurrence.yearly,
  };

  static Invoice _invoice(Map<String, dynamic> json) => Invoice(
        id: _str(json['id']),
        provider: _str(json['provider']),
        category: _str(json['category']),
        label: _str(json['label']),
        amount: _num(json['amount']),
        // `due_on` is a bare date; parsing it as local avoids a timezone
        // shift turning "due the 1st" into "due the 31st".
        dueOn: _localDate(json['due_on']),
        // Invoice.Status serialises as "due"/"paid" — note it does NOT share
        // the Transaction.Status vocabulary ("paye"), despite the overlap.
        status: _str(json['status']) == 'paid' ? InvoiceStatus.paid : InvoiceStatus.due,
        direction: _invoiceDirections[_str(json['direction'])] ?? InvoiceDirection.payable,
        recurrence: _invoiceRecurrences[_str(json['recurrence'])] ?? InvoiceRecurrence.none,
        overdue: json['overdue'] == true,
        settledExternally: json['settled_externally'] == true,
        paidAt: _dateOrNull(json['paid_at']),
        paidMethod: _strOrNull(json['paid_method']),
        paidRef: _strOrNull(json['paid_ref']),
        ref: _str(json['ref']),
        colorKey: _str(json['color_key']),
      );

  /// Parses `YYYY-MM-DD` into a local midnight. [DateTime.parse] would read
  /// it as UTC midnight, which in a negative-offset zone lands on the day
  /// before — the kind of bug that shows an invoice as overdue a day early.
  static DateTime? _localDate(dynamic value) {
    final text = _strOrNull(value);
    if (text == null) return null;
    final parts = text.split('-');
    if (parts.length != 3) return DateTime.tryParse(text)?.toLocal();
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2].substring(0, 2));
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  static CreditPlan _plan(Map<String, dynamic> json) => CreditPlan(
        id: _str(json['id']),
        label: _str(json['label']),
        price: _num(json['price']),
        detail: _str(json['detail']),
      );

  /// The UI keys operators by their slug (the "TO"/"MV" badges derive from
  /// it), while [buyPlan] only ever needs the numeric plan id — so the
  /// numeric operator id is deliberately dropped here.
  static TelecomOperator _operator(Map<String, dynamic> json) => TelecomOperator(
        id: _str(json['slug']),
        name: _str(json['name']),
        colorKey: _str(json['color_key']),
        plans: _list(json['plans']).map(_plan).toList(),
      );

  static const _kycStatuses = <String, KycLevelStatus>{
    'verified': KycLevelStatus.verified,
    'active': KycLevelStatus.active,
    'incomplete': KycLevelStatus.incomplete,
  };

  static KycLevel _kycLevel(Map<String, dynamic> json) => KycLevel(
        level: (json['level'] as num?)?.toInt() ?? 0,
        title: _str(json['title']),
        detail: _str(json['detail']),
        status: _kycStatuses[_str(json['status'])] ?? KycLevelStatus.incomplete,
      );

  // --- Reads ---------------------------------------------------------------

  @override
  Future<UserProfile> fetchUser() async => _user(await _client.get('/auth/me/') as Map<String, dynamic>);

  @override
  Future<List<Account>> fetchAccounts() async =>
      _list(await _client.get('/accounts/')).map(_account).toList();

  @override
  Future<WalletConfig> fetchConfig() async {
    final json = await _client.get('/config/') as Map<String, dynamic>;
    return WalletConfig(
      transferFee: _num(json['transfer_fee']),
      withdrawalFee: _num(json['withdrawal_fee']),
      // An empty string means "no ceiling at this KYC level".
      dailyOutboundCap: _numOrNull(json['daily_outbound_cap']),
      dailyInboundCap: _numOrNull(json['daily_inbound_cap']),
      kycLevel: (json['kyc_level'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  Future<bool> hasPin() async {
    final json = await _client.get('/auth/pin/') as Map<String, dynamic>;
    return json['pin_set'] == true;
  }

  @override
  Future<void> setPin({required String password, required String pin}) async {
    await _client.post('/auth/pin/', body: {'password': password, 'pin': pin});
  }

  @override
  Future<List<Contact>> fetchContacts() async => _list(await _client.get('/contacts/')).map(_contact).toList();

  @override
  Future<List<AppTransaction>> fetchTransactions() async =>
      _list(await _client.get('/transactions/')).map(_transaction).toList();

  @override
  Future<List<Invoice>> fetchInvoices() async => _list(await _client.get('/invoices/')).map(_invoice).toList();

  @override
  Future<List<TelecomOperator>> fetchOperators() async =>
      _list(await _client.get('/operators/')).map(_operator).toList();

  @override
  Future<List<KycLevel>> fetchKycLevels() async =>
      _list(await _client.get('/kyc-levels/')).map(_kycLevel).toList();

  /// Dashboard shortcuts are presentation-only — the backend exposes no
  /// endpoint for them, so they stay a client-side constant.
  @override
  Future<List<QuickService>> fetchQuickServices() async => const [
        QuickService(id: 'flooz', name: 'Flooz Moov', code: 'FLOOZ', colorKey: 'amber'),
        QuickService(id: 'tmoney', name: 'T-Money', code: 'T-MNY', colorKey: 'sky'),
        QuickService(id: 'wave', name: 'Wave', code: 'WAVE', colorKey: 'emerald'),
        QuickService(id: 'ceet', name: 'CEET', code: 'CEET', colorKey: 'rose'),
      ];

  // --- Accounts and jars ---------------------------------------------------

  @override
  Future<Account> createAccount({
    required AccountKind kind,
    required String label,
    num? targetAmount,
    String? colorKey,
    String? iconKey,
  }) async {
    final json = await _client.post('/accounts/', body: {
      'kind': kind.wire,
      'label': label,
      if (targetAmount != null) 'target_amount': targetAmount.toString(),
      if (colorKey != null) 'color_key': colorKey,
      if (iconKey != null) 'icon_key': iconKey,
    }) as Map<String, dynamic>;
    return _account(json);
  }

  @override
  Future<Account> updateAccount(String id, {String? label, num? targetAmount}) async {
    final json = await _client.patch('/accounts/$id/', body: {
      if (label != null) 'label': label,
      if (targetAmount != null) 'target_amount': targetAmount.toString(),
    }) as Map<String, dynamic>;
    return _account(json);
  }

  @override
  Future<List<Account>> closeAccount(String id) async =>
      _list(await _client.delete('/accounts/$id/')).map(_account).toList();

  @override
  Future<List<Account>> moveBetweenAccounts({
    required String fromAccountId,
    required String toAccountId,
    required num amount,
  }) async {
    final json = await _client.post('/accounts/move/', body: {
      'from_account_id': int.tryParse(fromAccountId) ?? fromAccountId,
      'to_account_id': int.tryParse(toAccountId) ?? toAccountId,
      'amount': amount.toString(),
    }) as Map<String, dynamic>;
    return _list(json['accounts']).map(_account).toList();
  }

  // --- Mutations -----------------------------------------------------------

  @override
  Future<TransferResult> sendMoney({
    required Contact contact,
    required num amount,
    String? motif,
    required String pin,
  }) async {
    final json = await _client.post('/wallet/transfer/', body: {
      'phone': contact.phone,
      'name': contact.name,
      'motif': motif ?? '',
      'amount': amount.toString(),
      'pin': pin,
    }) as Map<String, dynamic>;
    return (ref: _str(json['ref']), total: _num(json['total']));
  }

  @override
  Future<RechargeResult> recharge({
    required String method,
    required num amount,
    required String pin,
  }) async {
    final json = await _client.post('/wallet/recharge/', body: {
      'method': method,
      'amount': amount.toString(),
      'pin': pin,
    }) as Map<String, dynamic>;
    return (ref: _str(json['ref']),);
  }

  @override
  Future<WithdrawResult> withdraw({
    required String method,
    required num amount,
    required String pin,
  }) async {
    final json = await _client.post('/wallet/withdraw/', body: {
      'method': method,
      'amount': amount.toString(),
      'pin': pin,
    }) as Map<String, dynamic>;
    return (ref: _str(json['ref']), total: _num(json['total']));
  }

  @override
  Future<ActionResult?> payInvoice(String invoiceId, {String? method, String? pin}) async {
    // Body is optional server-side; sent only when there is something to
    // say, so the plain wallet-balance path stays byte-identical to the
    // request shape the API has always accepted.
    final body = <String, dynamic>{
      if (method != null) 'method': method,
      if (pin != null) 'pin': pin,
    };
    final json = await _client.post(
      '/invoices/$invoiceId/pay/',
      body: body.isEmpty ? null : body,
    ) as Map<String, dynamic>;
    return (ref: _str(json['ref']),);
  }

  /// The API takes the deadline as ISO `AAAA-MM-JJ`.
  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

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
    final json = await _client.post('/invoices/', body: {
      'provider': provider,
      'category': category,
      if (label != null && label.isNotEmpty) 'label': label,
      'amount': amount.toString(),
      'due_date': _isoDate(dueOn),
      'direction': direction.name,
      'recurrence': recurrence.wire,
    }) as Map<String, dynamic>;
    return _invoice(json);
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
    final json = await _client.patch('/invoices/$id/', body: {
      if (provider != null) 'provider': provider,
      if (category != null) 'category': category,
      if (label != null) 'label': label,
      if (amount != null) 'amount': amount.toString(),
      if (dueOn != null) 'due_date': _isoDate(dueOn),
      if (recurrence != null) 'recurrence': recurrence.wire,
    }) as Map<String, dynamic>;
    return _invoice(json);
  }

  @override
  Future<void> deleteInvoice(String id) async => _client.delete('/invoices/$id/');

  /// [operatorId] is unused: the backend addresses plans by their own id.
  @override
  Future<ActionResult?> buyPlan(String operatorId, String planId, {required String pin}) async {
    final json = await _client.post('/plans/$planId/buy/', body: {'pin': pin}) as Map<String, dynamic>;
    return (ref: _str(json['ref']),);
  }

  /// The UI (and [MockAppRepository]) name these flags in camelCase, while
  /// `UserService.toggleSecurity` only accepts the snake_case column names —
  /// anything else comes back as "Champ non modifiable.". Translating here
  /// keeps both repositories interchangeable behind one contract.
  static const _securityKeys = <String, String>{
    'pinEnabled': 'pin_enabled',
    'twoFaEnabled': 'two_fa_enabled',
    'notificationsEnabled': 'notifications_enabled',
  };

  @override
  Future<UserProfile> toggleSecurity(String key) async {
    final json = await _client.post(
      '/auth/toggle-security/',
      body: {'key': _securityKeys[key] ?? key},
    ) as Map<String, dynamic>;
    return _user(json);
  }

  @override
  Future<UserProfile> updateProfile({String? name, String? email, String? phone, String? language}) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (language != null) 'language': language,
    };
    return _user(await _client.patch('/auth/me/', body: body) as Map<String, dynamic>);
  }

  @override
  Future<Contact> addContact({required String name, required String phone}) async {
    final json = await _client.post('/contacts/', body: {
      'name': name,
      'phone': phone,
      'account_ref': 'Nouveau contact',
    }) as Map<String, dynamic>;
    return _contact(json);
  }

  // --- API keys (business only in the UI) ----------------------------------

  static ApiKey _apiKey(Map<String, dynamic> json) => ApiKey(
        id: _str(json['id']),
        label: _str(json['label']),
        masked: _str(json['masked']),
        active: json['active'] == true,
        createdAt: DateTime.tryParse(_str(json['created_at']))?.toLocal() ?? DateTime.now(),
      );

  @override
  Future<List<ApiKey>> fetchApiKeys() async =>
      _list(await _client.get('/api-keys/')).map(_apiKey).toList();

  @override
  Future<ApiKeyCreated> createApiKey({required String label}) async {
    final json = await _client.post('/api-keys/', body: {'label': label}) as Map<String, dynamic>;
    return ApiKeyCreated(
      id: _str(json['id']),
      label: _str(json['label']),
      // The create response is the one and only time we see the plaintext.
      value: _str(json['value']),
      createdAt: DateTime.tryParse(_str(json['created_at']))?.toLocal() ?? DateTime.now(),
    );
  }

  @override
  Future<void> revokeApiKey(String id) async {
    await _client.delete('/api-keys/$id');
  }

  // --- Team members --------------------------------------------------------

  static const _teamStatuses = <String, TeamMemberStatus>{
    'invited': TeamMemberStatus.invited,
    'active': TeamMemberStatus.active,
  };

  static TeamMember _member(Map<String, dynamic> json) => TeamMember(
        id: _str(json['id']),
        name: _str(json['name']),
        email: _str(json['email']),
        role: _str(json['role']),
        initials: _str(json['initials']),
        status: _teamStatuses[_str(json['status'])] ?? TeamMemberStatus.invited,
        createdAt: DateTime.tryParse(_str(json['created_at']))?.toLocal() ?? DateTime.now(),
      );

  @override
  Future<List<TeamMember>> fetchTeamMembers() async =>
      _list(await _client.get('/team/')).map(_member).toList();

  @override
  Future<TeamMember> inviteTeamMember({
    required String name,
    required String email,
    required String role,
  }) async {
    final json = await _client.post('/team/', body: {
      'name': name,
      'email': email,
      'role': role,
    }) as Map<String, dynamic>;
    return _member(json);
  }

  @override
  Future<void> removeTeamMember(String id) async {
    await _client.delete('/team/$id');
  }
}
