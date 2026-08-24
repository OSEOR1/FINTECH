enum TransactionKind { recharge, transferOut, transferIn, bill, withdrawal, credit }

enum TransactionStatus { valide, enCours, suspect, paye, echoue }

extension TransactionStatusLabel on TransactionStatus {
  String get label => switch (this) {
        TransactionStatus.valide => 'Validé',
        TransactionStatus.enCours => 'En cours',
        TransactionStatus.suspect => 'Suspect',
        TransactionStatus.paye => 'Payé',
        TransactionStatus.echoue => 'Échoué',
      };
}

class AppTransaction {
  final String id;
  final TransactionKind kind;
  final String label;
  final String meta;
  final num amount;
  final TransactionStatus status;
  final String ref;
  final DateTime timestamp;

  const AppTransaction({
    required this.id,
    required this.kind,
    required this.label,
    required this.meta,
    required this.amount,
    required this.status,
    required this.ref,
    required this.timestamp,
  });

  AppTransaction copyWith({TransactionStatus? status}) => AppTransaction(
        id: id,
        kind: kind,
        label: label,
        meta: meta,
        amount: amount,
        status: status ?? this.status,
        ref: ref,
        timestamp: timestamp,
      );
}
