/// Individual (default) vs company account. Kept as an enum instead of a
/// raw string so switches over it are exhaustive.
enum AccountType { personal, business }

class UserProfile {
  final String name;
  final String initials;
  final String phone;
  final String email;
  final String accountNumber;
  final String levelLabel;
  final num balance;
  final bool verified;
  final bool pinEnabled;
  final bool twoFaEnabled;
  final bool notificationsEnabled;
  final String language;
  final AccountType accountType;

  /// Non-null only on business accounts.
  final String? companyName;

  const UserProfile({
    required this.name,
    required this.initials,
    required this.phone,
    required this.email,
    required this.accountNumber,
    required this.levelLabel,
    required this.balance,
    required this.verified,
    required this.pinEnabled,
    required this.twoFaEnabled,
    required this.notificationsEnabled,
    required this.language,
    this.accountType = AccountType.personal,
    this.companyName,
  });

  bool get isBusiness => accountType == AccountType.business;

  UserProfile copyWith({
    String? name,
    String? phone,
    String? email,
    String? language,
    num? balance,
    bool? pinEnabled,
    bool? twoFaEnabled,
    bool? notificationsEnabled,
    String? companyName,
  }) {
    return UserProfile(
      name: name ?? this.name,
      initials: initials,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      accountNumber: accountNumber,
      levelLabel: levelLabel,
      balance: balance ?? this.balance,
      verified: verified,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      twoFaEnabled: twoFaEnabled ?? this.twoFaEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      language: language ?? this.language,
      accountType: accountType,
      companyName: companyName ?? this.companyName,
    );
  }
}
