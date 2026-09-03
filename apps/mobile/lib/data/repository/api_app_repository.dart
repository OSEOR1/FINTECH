import '../../core/api/api_client.dart';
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
        kind: _kinds[_str(json['kind'])] ?? TransactionKind.recharge,
        label: _str(json['label']),
        meta: _str(json['meta']),
        amount: _num(json['amount']),
        status: _statuses[_str(json['status'])] ?? TransactionStatus.valide,
        ref: _str(json['ref']),
        timestamp: DateTime.tryParse(_str(json['created_at']))?.toLocal() ?? DateTime.now(),
      );

  static Invoice _invoice(Map<String, dynamic> json) => Invoice(
        id: _str(json['id']),
        provider: _str(json['provider']),
        category: _str(json['category']),
        label: _str(json['label']),
        amount: _num(json['amount']),
        dueDate: _str(json['due_date']),
        // Invoice.Status serialises as "due"/"paid" — note it does NOT share
        // the Transaction.Status vocabulary ("paye"), despite the overlap.
        status: _str(json['status']) == 'paid' ? InvoiceStatus.paid : InvoiceStatus.due,
        ref: _str(json['ref']),
        colorKey: _str(json['color_key']),
      );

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

  // --- Mutations -----------------------------------------------------------

  @override
  Future<TransferResult> sendMoney({required Contact contact, required num amount, String? motif}) async {
    final json = await _client.post('/wallet/transfer/', body: {
      'phone': contact.phone,
      'name': contact.name,
      'motif': motif ?? '',
      'amount': amount.toString(),
    }) as Map<String, dynamic>;
    return (ref: _str(json['ref']), total: _num(json['total']));
  }

  @override
  Future<RechargeResult> recharge({required String method, required num amount}) async {
    final json = await _client.post('/wallet/recharge/', body: {
      'method': method,
      'amount': amount.toString(),
    }) as Map<String, dynamic>;
    return (ref: _str(json['ref']),);
  }

  @override
  Future<WithdrawResult> withdraw({required String method, required num amount}) async {
    final json = await _client.post('/wallet/withdraw/', body: {
      'method': method,
      'amount': amount.toString(),
    }) as Map<String, dynamic>;
    return (ref: _str(json['ref']), total: _num(json['total']));
  }

  @override
  Future<ActionResult?> payInvoice(String invoiceId, {String? method}) async {
    // Body is optional server-side; sent only when a method is chosen so the
    // wallet-balance path stays byte-identical to the pre-multi-method one.
    final json = await _client.post(
      '/invoices/$invoiceId/pay/',
      body: method == null ? null : {'method': method},
    ) as Map<String, dynamic>;
    return (ref: _str(json['ref']),);
  }

  @override
  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required String dueDate,
  }) async {
    final json = await _client.post('/invoices/', body: {
      'provider': provider,
      'category': category,
      if (label != null && label.isNotEmpty) 'label': label,
      'amount': amount.toString(),
      'due_date': dueDate,
    }) as Map<String, dynamic>;
    return _invoice(json);
  }

  /// [operatorId] is unused: the backend addresses plans by their own id.
  @override
  Future<ActionResult?> buyPlan(String operatorId, String planId) async {
    final json = await _client.post('/plans/$planId/buy/') as Map<String, dynamic>;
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
