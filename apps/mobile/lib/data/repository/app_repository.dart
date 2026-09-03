import '../models/api_key.dart';
import '../models/contact.dart';
import '../models/invoice.dart';
import '../models/kyc_level.dart';
import '../models/operator.dart';
import '../models/quick_service.dart';
import '../models/team_member.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';

typedef TransferResult = ({String ref, num total});
typedef RechargeResult = ({String ref});
typedef WithdrawResult = ({String ref, num total});
typedef ActionResult = ({String ref});

/// Contract for everything the app needs from a backend.
///
/// [MockAppRepository] is the in-memory implementation used today. Swapping
/// in a real client later (e.g. `ApiAppRepository` calling the same REST/
/// GraphQL API the web app uses) means implementing this interface only —
/// no UI or state-management code needs to change.
abstract class AppRepository {
  Future<UserProfile> fetchUser();
  Future<List<Contact>> fetchContacts();
  Future<List<AppTransaction>> fetchTransactions();
  Future<List<Invoice>> fetchInvoices();
  Future<List<TelecomOperator>> fetchOperators();
  Future<List<KycLevel>> fetchKycLevels();
  Future<List<QuickService>> fetchQuickServices();

  Future<TransferResult> sendMoney({required Contact contact, required num amount, String? motif});
  Future<RechargeResult> recharge({required String method, required num amount});
  Future<WithdrawResult> withdraw({required String method, required num amount});

  /// [method] omitted (or the sentinel `"Solde easyExchange"`) debits the
  /// wallet as before; any other value marks the invoice paid through an
  /// external channel and leaves the balance untouched.
  Future<ActionResult?> payInvoice(String invoiceId, {String? method});
  Future<ActionResult?> buyPlan(String operatorId, String planId);

  /// Creates a new outstanding invoice. Optional [label] falls back to the
  /// backend default (`Facture {provider} — {category}`) when omitted.
  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required String dueDate,
  });

  Future<UserProfile> toggleSecurity(String key);
  Future<UserProfile> updateProfile({String? name, String? email, String? phone, String? language});
  Future<Contact> addContact({required String name, required String phone});

  // Business-only surface — see [UserProfile.isBusiness]. Every implementation
  // must serve these endpoints regardless of the current user, so the UI can
  // decide when to show them without extra plumbing.

  Future<List<ApiKey>> fetchApiKeys();
  Future<ApiKeyCreated> createApiKey({required String label});
  Future<void> revokeApiKey(String id);

  Future<List<TeamMember>> fetchTeamMembers();
  Future<TeamMember> inviteTeamMember({required String name, required String email, required String role});
  Future<void> removeTeamMember(String id);
}
