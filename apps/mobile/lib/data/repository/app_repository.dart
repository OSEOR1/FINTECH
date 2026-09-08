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

typedef TransferResult = ({String ref, num total});
typedef RechargeResult = ({String ref});
typedef WithdrawResult = ({String ref, num total});
typedef ActionResult = ({String ref});

/// Contract for everything the app needs from a backend.
///
/// Every money-moving call takes a [pin]. It is verified server-side — the
/// client no longer decides whether a payment is authorised, it just carries
/// the answer.
abstract class AppRepository {
  Future<UserProfile> fetchUser();
  Future<List<Account>> fetchAccounts();
  Future<WalletConfig> fetchConfig();
  Future<List<Contact>> fetchContacts();
  Future<List<AppTransaction>> fetchTransactions();
  Future<List<Invoice>> fetchInvoices();
  Future<List<TelecomOperator>> fetchOperators();
  Future<List<KycLevel>> fetchKycLevels();
  Future<List<QuickService>> fetchQuickServices();

  /// Whether the user has chosen a transaction PIN yet. A user who hasn't
  /// is prompted to set one rather than waved through.
  Future<bool> hasPin();
  Future<void> setPin({required String password, required String pin});

  // --- Accounts and jars ---------------------------------------------------

  /// [kind] is `sub` or `jar`; the main account is never user-created.
  Future<Account> createAccount({
    required AccountKind kind,
    required String label,
    num? targetAmount,
    String? colorKey,
    String? iconKey,
  });

  Future<Account> updateAccount(String id, {String? label, num? targetAmount});

  /// Closes an account, sweeping any remaining balance back to the main one.
  Future<List<Account>> closeAccount(String id);

  /// Moves money between two of the user's own accounts. Neither income nor
  /// spending — the history hides these by default.
  Future<List<Account>> moveBetweenAccounts({
    required String fromAccountId,
    required String toAccountId,
    required num amount,
  });

  // --- Money ---------------------------------------------------------------

  Future<TransferResult> sendMoney({
    required Contact contact,
    required num amount,
    String? motif,
    required String pin,
  });

  Future<RechargeResult> recharge({required String method, required num amount, required String pin});
  Future<WithdrawResult> withdraw({required String method, required num amount, required String pin});

  /// [method] omitted (or the sentinel `"Solde easyExchange"`) debits the
  /// active account. `"Caisse — <nom>"` debits that jar. Anything else marks
  /// the invoice settled outside easyExchange, moving no money — and needs
  /// no [pin], because none of our money moves.
  Future<ActionResult?> payInvoice(String invoiceId, {String? method, String? pin});
  Future<ActionResult?> buyPlan(String operatorId, String planId, {required String pin});

  // --- Invoices ------------------------------------------------------------

  Future<Invoice> createInvoice({
    required String provider,
    required String category,
    String? label,
    required num amount,
    required DateTime dueOn,
    InvoiceDirection direction = InvoiceDirection.payable,
    InvoiceRecurrence recurrence = InvoiceRecurrence.none,
  });

  Future<Invoice> updateInvoice(
    String id, {
    String? provider,
    String? category,
    String? label,
    num? amount,
    DateTime? dueOn,
    InvoiceRecurrence? recurrence,
  });

  Future<void> deleteInvoice(String id);

  // --- Profile -------------------------------------------------------------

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
