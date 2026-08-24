enum KycLevelStatus { verified, active, incomplete }

class KycLevel {
  final int level;
  final String title;
  final String detail;
  final KycLevelStatus status;

  const KycLevel({required this.level, required this.title, required this.detail, required this.status});
}
