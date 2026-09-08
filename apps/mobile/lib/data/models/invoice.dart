enum InvoiceStatus { due, paid }

/// Which way the money goes. [payable] is a bill the user owes — the only
/// kind that existed before. [receivable] is one they have issued and are
/// waiting to be paid for.
enum InvoiceDirection { payable, receivable }

enum InvoiceRecurrence { none, weekly, monthly, quarterly, yearly }

extension InvoiceRecurrenceLabel on InvoiceRecurrence {
  String get wire => name;

  String get label => switch (this) {
        InvoiceRecurrence.none => 'Une seule fois',
        InvoiceRecurrence.weekly => 'Chaque semaine',
        InvoiceRecurrence.monthly => 'Chaque mois',
        InvoiceRecurrence.quarterly => 'Chaque trimestre',
        InvoiceRecurrence.yearly => 'Chaque année',
      };

  /// Short form for a badge next to the amount.
  String get badge => switch (this) {
        InvoiceRecurrence.none => '',
        InvoiceRecurrence.weekly => '/sem.',
        InvoiceRecurrence.monthly => '/mois',
        InvoiceRecurrence.quarterly => '/trim.',
        InvoiceRecurrence.yearly => '/an',
      };
}

class Invoice {
  final String id;
  final String provider;
  final String category;
  final String label;
  final num amount;

  /// A real date now, not a display string — which is what makes overdue
  /// detection and "due in 3 days" possible. Null means no deadline.
  final DateTime? dueOn;
  final InvoiceStatus status;
  final InvoiceDirection direction;
  final InvoiceRecurrence recurrence;

  /// Computed server-side so the whole app agrees on what "late" means.
  final bool overdue;

  /// True when the user settled this outside easyExchange — no money moved
  /// through the wallet, so the ledger row for it is worth zero.
  final bool settledExternally;
  final DateTime? paidAt;
  final String? paidMethod;

  /// Reference of the transaction that settled it, for the receipt link.
  final String? paidRef;
  final String ref;
  final String colorKey;

  const Invoice({
    required this.id,
    required this.provider,
    required this.category,
    required this.label,
    required this.amount,
    required this.dueOn,
    required this.status,
    required this.direction,
    required this.recurrence,
    required this.overdue,
    required this.settledExternally,
    required this.paidAt,
    required this.paidMethod,
    required this.paidRef,
    required this.ref,
    required this.colorKey,
  });

  bool get isReceivable => direction == InvoiceDirection.receivable;
  bool get isRecurring => recurrence != InvoiceRecurrence.none;

  /// Whole days until the deadline. Negative once it has passed, null when
  /// there is no deadline at all.
  int? get daysUntilDue {
    final due = dueOn;
    if (due == null) return null;
    final today = DateTime.now();
    return DateTime(due.year, due.month, due.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
  }

  Invoice copyWith({InvoiceStatus? status}) => Invoice(
        id: id,
        provider: provider,
        category: category,
        label: label,
        amount: amount,
        dueOn: dueOn,
        status: status ?? this.status,
        direction: direction,
        recurrence: recurrence,
        overdue: overdue,
        settledExternally: settledExternally,
        paidAt: paidAt,
        paidMethod: paidMethod,
        paidRef: paidRef,
        ref: ref,
        colorKey: colorKey,
      );
}
