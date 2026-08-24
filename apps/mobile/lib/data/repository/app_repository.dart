import '../models/contact.dart';
import '../models/invoice.dart';
import '../models/kyc_level.dart';
import '../models/operator.dart';
import '../models/quick_service.dart';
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
  Future<ActionResult?> payInvoice(String invoiceId);
  Future<ActionResult?> buyPlan(String operatorId, String planId);

  Future<UserProfile> toggleSecurity(String key);
  Future<UserProfile> updateProfile({String? name, String? email, String? phone, String? language});
  Future<Contact> addContact({required String name, required String phone});
}
