enum TransactionKind {
  recharge,
  transferOut,
  transferIn,
  bill,
  withdrawal,
  credit,

  /// The fee on a transfer or withdrawal, as its own row. Fees used to be
  /// taken from the balance without ever appearing here, so a statement
  /// never added up to the balance.
  fee,

  /// Money moved between two of the user's own accounts. Neither income nor
  /// spending — hidden from the history by default.
  move,
}

enum TransactionStatus { valide, enCours, suspect, paye, echoue }

extension TransactionStatusLabel on TransactionStatus {
  String get label => switch (this) {
        TransactionStatus.valide => 'Validé',
        TransactionStatus.enCours => 'En cours',
        TransactionStatus.suspect => 'Suspect',
        TransactionStatus.paye => 'Payé',
        TransactionStatus.echoue => 'Échoué',
      };

  /// Only the states worth interrupting the user for get a badge; a
  /// validated transaction is the norm and doesn't need labelling.
  bool get isNoteworthy => this != TransactionStatus.valide && this != TransactionStatus.paye;
}

class AppTransaction {
  final String id;

  /// Which pocket it moved. Null only for rows written before accounts existed.
  final String? accountId;

  /// The other side, when there is one.
  final String? counterAccountId;
  final TransactionKind kind;
  final String label;

  /// Free-text subtitle — a motif, the method used. Never a relative time:
  /// this used to be persisted as "À l'instant" and froze there, so every
  /// transaction in history claimed to be seconds old. Use [timestamp].
  final String meta;
  final num amount;
  final TransactionStatus status;
  final String ref;
  final DateTime timestamp;

  const AppTransaction({
    required this.id,
    required this.accountId,
    required this.counterAccountId,
    required this.kind,
    required this.label,
    required this.meta,
    required this.amount,
    required this.status,
    required this.ref,
    required this.timestamp,
  });

  /// A bill settled outside easyExchange is recorded at zero: it happened,
  /// but none of our money moved.
  bool get isZeroValue => amount == 0;

  AppTransaction copyWith({TransactionStatus? status}) => AppTransaction(
        id: id,
        accountId: accountId,
        counterAccountId: counterAccountId,
        kind: kind,
        label: label,
        meta: meta,
        amount: amount,
        status: status ?? this.status,
        ref: ref,
        timestamp: timestamp,
      );
}
