import 'package:intl/intl.dart';

/// Formatting helpers mirrored from apps/web/src/lib/format.ts so both
/// clients render numbers, currency and dates identically.
class Formatters {
  Formatters._();

  static final NumberFormat _amount = NumberFormat.decimalPattern('fr_FR');

  static String amount(num value) => _amount.format(value.abs().round());

  static String signed(num value) {
    final sign = value >= 0 ? '+' : '-';
    return '$sign${amount(value)}';
  }

  static String cfa(num value) => '${amount(value)} FCFA';

  static String compact(num value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1).replaceAll('.', ',')}K';
    }
    return amount(value);
  }

  static String dateLong(DateTime date) {
    final formatted = DateFormat('EEEE d MMMM y', 'fr_FR').format(date);
    return formatted[0].toUpperCase() + formatted.substring(1);
  }

  static String genRef(String prefix) {
    final now = DateTime.now();
    final rand = 10000 + (DateTime.now().microsecondsSinceEpoch % 89999);
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$prefix-$y$m$d-$rand';
  }
}
