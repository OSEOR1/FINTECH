import '../models/contact.dart';
import '../models/invoice.dart';
import '../models/kyc_level.dart';
import '../models/operator.dart';
import '../models/quick_service.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';

/// Static seed data mirrored from apps/web/src/data/mockData.ts so the two
/// clients demo identically until they're wired to a shared backend.
class MockData {
  /// Matches MockAppRepository's main account id — the demo transactions all
  /// belong to it.
  static const _main = 'acc-main';

  MockData._();

  static const transferFee = 250;
  static const withdrawalFee = 100;
  static const dailyTransferLimit = 200000;

  static UserProfile initialUser() => const UserProfile(
        name: 'Afi Koami',
        initials: 'AK',
        phone: '+228 90 12 34 56',
        email: 'afi.koami@easyexchange.tg',
        accountNumber: 'EX-2026-004471',
        levelLabel: 'Niveau intermédiaire',
        balance: 245800,
        verified: true,
        pinEnabled: true,
        twoFaEnabled: true,
        notificationsEnabled: true,
        language: 'Français',
      );

  static List<Contact> initialContacts() => const [
        Contact(id: 'c1', name: 'Koffi Mensah', phone: '+228 90 12 34 56', accountRef: 'EX-2026-001182', initials: 'KM'),
        Contact(id: 'c2', name: 'Ama Sena', phone: '+228 91 22 45 09', accountRef: 'EX-2026-003390', initials: 'AS'),
        Contact(id: 'c3', name: 'Edem Atsu', phone: '+228 92 87 61 14', accountRef: 'EX-2026-002207', initials: 'EA'),
        Contact(id: 'c4', name: 'Yawa Agbeko', phone: '+228 93 45 78 20', accountRef: 'EX-2026-004552', initials: 'YA'),
      ];

  static List<AppTransaction> initialTransactions() {
    final now = DateTime.now();
    return [
      AppTransaction(
        accountId: _main,
        counterAccountId: null,
        id: 't1',
        kind: TransactionKind.recharge,
        label: 'Recharge T-Money',
        meta: 'T-Money',
        amount: 50000,
        status: TransactionStatus.valide,
        ref: 'TMN-20260609-40021',
        timestamp: now.subtract(const Duration(hours: 3)),
      ),
      AppTransaction(
        accountId: _main,
        counterAccountId: null,
        id: 't2',
        kind: TransactionKind.transferOut,
        label: 'Transfert vers Koffi M.',
        meta: 'Loyer',
        amount: -15000,
        status: TransactionStatus.valide,
        ref: 'TRF-20260608-83210',
        timestamp: now.subtract(const Duration(hours: 20)),
      ),
      AppTransaction(
        accountId: _main,
        counterAccountId: null,
        id: 't3',
        kind: TransactionKind.bill,
        label: 'Facture CEET',
        meta: 'Solde easyExchange',
        amount: -12500,
        status: TransactionStatus.paye,
        ref: 'CEET-20260608-88274',
        timestamp: now.subtract(const Duration(hours: 30)),
      ),
      AppTransaction(
        accountId: _main,
        counterAccountId: null,
        id: 't4',
        kind: TransactionKind.recharge,
        label: 'Recharge Wave',
        meta: 'Wave',
        amount: 100000,
        status: TransactionStatus.valide,
        ref: 'WAV-20260607-10093',
        timestamp: now.subtract(const Duration(hours: 48)),
      ),
      AppTransaction(
        accountId: _main,
        counterAccountId: null,
        id: 't5',
        kind: TransactionKind.transferIn,
        label: 'Reçu de Ama Sena',
        meta: 'Remboursement',
        amount: 30000,
        status: TransactionStatus.valide,
        ref: 'TRF-20260605-33812',
        timestamp: now.subtract(const Duration(hours: 96)),
      ),
      AppTransaction(
        accountId: _main,
        counterAccountId: null,
        id: 't6',
        kind: TransactionKind.withdrawal,
        label: 'Retrait vers Mobile Money',
        meta: 'Flooz (Moov)',
        amount: -20000,
        status: TransactionStatus.valide,
        ref: 'WDR-20260603-77120',
        timestamp: now.subtract(const Duration(hours: 144)),
      ),
    ];
  }

  static List<QuickService> quickServices() => const [
        QuickService(id: 'flooz', name: 'Flooz Moov', code: 'FLOOZ', colorKey: 'amber'),
        QuickService(id: 'tmoney', name: 'T-Money', code: 'T-MNY', colorKey: 'sky'),
        QuickService(id: 'wave', name: 'Wave', code: 'WAVE', colorKey: 'emerald'),
        QuickService(id: 'ceet', name: 'CEET', code: 'CEET', colorKey: 'rose'),
      ];

  /// Deadlines are relative to today so the demo always has one bill that
  /// is comfortably ahead and one that is already late — the overdue state
  /// is worth seeing without editing fixtures.
  static List<Invoice> initialInvoices() {
    final today = DateTime.now();
    DateTime inDays(int d) => DateTime(today.year, today.month, today.day + d);

    Invoice due({
      required String id,
      required String provider,
      required String category,
      required String label,
      required num amount,
      required DateTime dueOn,
      required String ref,
      required String colorKey,
      InvoiceRecurrence recurrence = InvoiceRecurrence.none,
    }) =>
        Invoice(
          id: id,
          provider: provider,
          category: category,
          label: label,
          amount: amount,
          dueOn: dueOn,
          status: InvoiceStatus.due,
          direction: InvoiceDirection.payable,
          recurrence: recurrence,
          overdue: dueOn.isBefore(inDays(0)),
          settledExternally: false,
          paidAt: null,
          paidMethod: null,
          paidRef: null,
          ref: ref,
          colorKey: colorKey,
        );

    return [
      due(
        id: 'inv1',
        provider: 'CEET',
        category: 'Électricité',
        label: 'Facture CEET — ce mois',
        amount: 12500,
        dueOn: inDays(-3),
        ref: 'CEET-88301',
        colorKey: 'rose',
        recurrence: InvoiceRecurrence.monthly,
      ),
      due(
        id: 'inv2',
        provider: 'YAS',
        category: 'Eau',
        label: 'Facture YAS — ce mois',
        amount: 6200,
        dueOn: inDays(4),
        ref: 'YAS-40217',
        colorKey: 'cyan',
        recurrence: InvoiceRecurrence.monthly,
      ),
      due(
        id: 'inv3',
        provider: 'Togocom',
        category: 'Internet',
        label: 'Abonnement Internet Togocom',
        amount: 15000,
        dueOn: inDays(12),
        ref: 'TGC-90114',
        colorKey: 'indigo',
        recurrence: InvoiceRecurrence.monthly,
      ),
    ];
  }

  static List<TelecomOperator> operators() => const [
        TelecomOperator(
          id: 'togocel',
          name: 'Togocel — Crédit & forfaits',
          colorKey: 'indigo',
          plans: [
            CreditPlan(id: 'tg-credit-1000', label: 'Crédit de communication', price: 1000, detail: 'Crédit direct'),
            CreditPlan(id: 'tg-credit-2000', label: 'Crédit de communication', price: 2000, detail: 'Crédit direct'),
            CreditPlan(id: 'tg-data-5go', label: 'Forfait Internet 5 Go', price: 3000, detail: 'Valable 30 jours'),
            CreditPlan(id: 'tg-data-10go', label: 'Forfait Internet 10 Go', price: 5000, detail: 'Valable 30 jours'),
          ],
        ),
        TelecomOperator(
          id: 'moov',
          name: 'Moov Togo — Crédit & forfaits',
          colorKey: 'amber',
          plans: [
            CreditPlan(id: 'mv-credit-1000', label: 'Crédit de communication', price: 1000, detail: 'Crédit direct'),
            CreditPlan(id: 'mv-credit-2000', label: 'Crédit de communication', price: 2000, detail: 'Crédit direct'),
            CreditPlan(id: 'mv-data-5go', label: 'Forfait Internet 5 Go', price: 2800, detail: 'Valable 30 jours'),
            CreditPlan(id: 'mv-data-10go', label: 'Forfait Internet 10 Go', price: 4800, detail: 'Valable 30 jours'),
          ],
        ),
      ];

  static List<KycLevel> kycLevels() => const [
        KycLevel(
          level: 1,
          title: 'Niveau 1 — Basique',
          detail: 'Numéro de téléphone · Dépôt 50 000 / jour',
          status: KycLevelStatus.verified,
        ),
        KycLevel(
          level: 2,
          title: 'Niveau 2 — Intermédiaire',
          detail: 'CNI / Passeport · Dépôt 500 000 / jour',
          status: KycLevelStatus.active,
        ),
        KycLevel(
          level: 3,
          title: 'Niveau 3 — Avancé',
          detail: 'Justificatif domicile · Plafonds illimités',
          status: KycLevelStatus.incomplete,
        ),
      ];

  static CreditPlan? findPlan(String operatorId, String planId) {
    for (final op in operators()) {
      if (op.id != operatorId) continue;
      for (final plan in op.plans) {
        if (plan.id == planId) return plan;
      }
    }
    return null;
  }
}
