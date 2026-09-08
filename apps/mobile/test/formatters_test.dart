import 'package:easyexchange_mobile/core/format/formatters.dart';
import 'package:easyexchange_mobile/core/text/initials.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR', null));

  /// The backend used to persist the *string* "À l'instant" next to each
  /// transaction, so every row in the history claimed to be seconds old
  /// forever. Relative time is a rendering concern; these lock in that it
  /// is now computed from the timestamp on every build.
  group('relative time', () {
    final now = DateTime(2026, 9, 8, 14, 30);

    test('a moment ago', () {
      expect(Formatters.relative(now.subtract(const Duration(seconds: 20)), now: now), "À l'instant");
      expect(Formatters.relative(now.subtract(const Duration(minutes: 7)), now: now), 'Il y a 7 min');
    });

    test('earlier today', () {
      expect(Formatters.relative(now.subtract(const Duration(hours: 5)), now: now), 'Il y a 5 h');
    });

    test('yesterday and this week', () {
      expect(Formatters.relative(DateTime(2026, 9, 7, 9), now: now), 'Hier');
      expect(Formatters.relative(DateTime(2026, 9, 5, 9), now: now), 'Il y a 3 jours');
    });

    test('past a week it becomes a date, and the year only when it differs', () {
      expect(Formatters.relative(DateTime(2026, 7, 12), now: now), isNot(contains('jours')));
      expect(Formatters.relative(DateTime(2026, 7, 12), now: now), isNot(contains('2026')));
      expect(Formatters.relative(DateTime(2025, 7, 12), now: now), contains('2025'));
    });

    test('a clock skew into the future does not produce a negative count', () {
      expect(Formatters.relative(now.add(const Duration(minutes: 3)), now: now), "À l'instant");
    });
  });

  group('invoice deadlines', () {
    final now = DateTime(2026, 9, 8);

    test('urgency first, date second', () {
      expect(Formatters.dueLabel(DateTime(2026, 9, 8), now: now), "Échéance aujourd'hui");
      expect(Formatters.dueLabel(DateTime(2026, 9, 9), now: now), 'Échéance demain');
      expect(Formatters.dueLabel(DateTime(2026, 9, 12), now: now), 'Échéance dans 4 jours');
      expect(Formatters.dueLabel(DateTime(2026, 9, 5), now: now), 'En retard de 3 jours');
      expect(Formatters.dueLabel(DateTime(2026, 9, 7), now: now), 'En retard de 1 jour');
    });

    test('a bill with no deadline says so instead of rendering null', () {
      expect(Formatters.dueLabel(null, now: now), 'Sans échéance');
    });

    test('a distant deadline falls back to the date', () {
      expect(Formatters.dueLabel(DateTime(2026, 12, 1), now: now), contains('décembre'));
    });
  });

  /// `value.substring(0, 2)` was scattered across four screens against
  /// strings the user types in. A one-character provider threw a RangeError
  /// and took the whole Factures page down with it.
  group('badge initials', () {
    test('a one-character name does not throw', () {
      expect(initialsOf('X'), 'X');
      expect(initialsOf(''), '??');
      expect(initialsOf('   '), '??');
    });

    test('multi-word names give their initials', () {
      expect(initialsOf('Compte principal'), 'CP');
      expect(initialsOf('orange-money'), 'OM');
    });

    test('single words give their first two letters', () {
      expect(initialsOf('CEET'), 'CE');
      expect(initialsOf('togocel'), 'TO');
    });

    test('the reference prefix is equally safe', () {
      expect(refPrefixOf('CEET'), 'CEET');
      expect(refPrefixOf('YAS'), 'YAS');
      expect(refPrefixOf('X'), 'X');
      expect(refPrefixOf(''), 'INV');
    });
  });
}
