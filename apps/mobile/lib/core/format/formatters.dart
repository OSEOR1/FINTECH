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

  /// "À l'instant", "Il y a 3 h", "Hier", "12 mars" — computed from the
  /// timestamp every time it is rendered.
  ///
  /// The backend used to persist the *string* "À l'instant" alongside each
  /// transaction, which froze the moment the row was written and left every
  /// entry in the history claiming to be seconds old. Relative time is a
  /// rendering concern; it belongs here.
  static String relative(DateTime when, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(when);

    if (diff.isNegative) return "À l'instant";
    if (diff.inMinutes < 1) return "À l'instant";
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';

    final today = DateTime(reference.year, reference.month, reference.day);
    final thatDay = DateTime(when.year, when.month, when.day);
    final days = today.difference(thatDay).inDays;
    if (days == 1) return 'Hier';
    if (days < 7) return 'Il y a $days jours';

    // Past a week, an absolute date is more useful than a count. The year
    // only earns its place once it stops being the current one.
    final pattern = when.year == reference.year ? 'd MMM' : 'd MMM y';
    return DateFormat(pattern, 'fr_FR').format(when);
  }

  /// Full timestamp for a receipt or a detail sheet.
  static String dateTimeFull(DateTime when) =>
      DateFormat("d MMMM y 'à' HH:mm", 'fr_FR').format(when);

  /// "15 mars 2026" — for an invoice deadline.
  static String dateMedium(DateTime date) => DateFormat('d MMMM y', 'fr_FR').format(date);

  /// How an invoice deadline reads on a card: urgency first, date second.
  static String dueLabel(DateTime? due, {DateTime? now}) {
    if (due == null) return 'Sans échéance';
    final reference = now ?? DateTime.now();
    final days = DateTime(due.year, due.month, due.day)
        .difference(DateTime(reference.year, reference.month, reference.day))
        .inDays;
    if (days < 0) return 'En retard de ${-days} jour${days == -1 ? '' : 's'}';
    if (days == 0) return "Échéance aujourd'hui";
    if (days == 1) return 'Échéance demain';
    if (days <= 7) return 'Échéance dans $days jours';
    return 'Échéance ${dateMedium(due)}';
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
