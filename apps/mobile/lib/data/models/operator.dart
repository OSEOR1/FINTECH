class CreditPlan {
  final String id;
  final String label;
  final num price;
  final String detail;

  const CreditPlan({required this.id, required this.label, required this.price, required this.detail});
}

class TelecomOperator {
  final String id;
  final String name;
  final String colorKey;
  final List<CreditPlan> plans;

  const TelecomOperator({required this.id, required this.name, required this.colorKey, required this.plans});
}
