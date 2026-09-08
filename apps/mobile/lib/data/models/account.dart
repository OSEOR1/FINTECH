/// What a balance is for.
///
/// The distinction that matters is whether money can arrive from outside:
/// [main] and [sub] both carry an account number, [jar] deliberately does
/// not. That single difference is what separates "a second account" from
/// "an envelope inside my money".
enum AccountKind { main, sub, jar }

extension AccountKindLabel on AccountKind {
  String get wire => switch (this) {
        AccountKind.main => 'main',
        AccountKind.sub => 'sub',
        AccountKind.jar => 'jar',
      };

  /// Singular, for a heading.
  String get label => switch (this) {
        AccountKind.main => 'Compte principal',
        AccountKind.sub => 'Compte secondaire',
        AccountKind.jar => 'Caisse',
      };

  bool get isAddressable => this != AccountKind.jar;
}

class Account {
  final String id;
  final AccountKind kind;
  final String label;

  /// Null for a jar — nothing outside easyExchange can pay into one.
  final String? accountNumber;
  final num balance;

  /// Jars only: the savings goal behind the progress bar.
  final num? targetAmount;
  final String colorKey;
  final String iconKey;
  final bool archived;

  const Account({
    required this.id,
    required this.kind,
    required this.label,
    required this.accountNumber,
    required this.balance,
    required this.targetAmount,
    required this.colorKey,
    required this.iconKey,
    required this.archived,
  });

  bool get isMain => kind == AccountKind.main;
  bool get isJar => kind == AccountKind.jar;

  /// How full the jar is, 0..1. Null when there is no goal to measure against.
  double? get progress {
    final target = targetAmount;
    if (target == null || target <= 0) return null;
    return (balance / target).clamp(0.0, 1.0).toDouble();
  }

  bool get goalReached {
    final target = targetAmount;
    return target != null && target > 0 && balance >= target;
  }

  Account copyWith({num? balance, String? label, num? targetAmount}) => Account(
        id: id,
        kind: kind,
        label: label ?? this.label,
        accountNumber: accountNumber,
        balance: balance ?? this.balance,
        targetAmount: targetAmount ?? this.targetAmount,
        colorKey: colorKey,
        iconKey: iconKey,
        archived: archived,
      );
}
