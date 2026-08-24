enum InvoiceStatus { due, paid }

class Invoice {
  final String id;
  final String provider;
  final String category;
  final String label;
  final num amount;
  final String dueDate;
  final InvoiceStatus status;
  final String ref;
  final String colorKey;

  const Invoice({
    required this.id,
    required this.provider,
    required this.category,
    required this.label,
    required this.amount,
    required this.dueDate,
    required this.status,
    required this.ref,
    required this.colorKey,
  });

  Invoice copyWith({InvoiceStatus? status}) => Invoice(
        id: id,
        provider: provider,
        category: category,
        label: label,
        amount: amount,
        dueDate: dueDate,
        status: status ?? this.status,
        ref: ref,
        colorKey: colorKey,
      );
}
