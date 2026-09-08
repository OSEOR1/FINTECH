import 'package:easyexchange_mobile/core/theme/app_theme.dart';
import 'package:easyexchange_mobile/core/widgets/payment_method_picker.dart';
import 'package:easyexchange_mobile/data/models/account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Account _jar(String id, String label, num balance, {num? target}) => Account(
      id: id,
      kind: AccountKind.jar,
      label: label,
      accountNumber: null,
      balance: balance,
      targetAmount: target,
      colorKey: 'emerald',
      iconKey: 'savings',
      archived: false,
    );

Future<PaymentSelection?> _open(
  WidgetTester tester, {
  required num amount,
  required List<Account> jars,
  List<PaymentCategory> categories = PaymentCategory.values,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  PaymentSelection? result;
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              result = await showPaymentMethodPicker(
                context,
                amount: amount,
                walletBalance: 500000,
                categories: categories,
                jars: jars,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return result;
}

Future<void> _continue(WidgetTester tester) async {
  final cta = find.text('Continuer');
  await tester.ensureVisible(cta);
  await tester.pumpAndSettle();
  await tester.tap(cta);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the caisse category is hidden when the user has none', (tester) async {
    await _open(tester, amount: 5000, jars: const []);

    // Offering an empty category would be a dead end, so the picker drops it
    // rather than making every caller check first.
    expect(find.text('Mes caisses'), findsNothing);
    expect(find.text('Mobile Money'), findsOneWidget);
  });

  testWidgets('lists every caisse with its own balance', (tester) async {
    await _open(tester, amount: 5000, jars: [
      _jar('1', 'Loyer', 25000, target: 100000),
      _jar('2', 'Scolarité', 8000),
    ]);

    await tester.tap(find.text('Mes caisses'));
    await tester.pumpAndSettle();

    expect(find.text('Loyer'), findsOneWidget);
    expect(find.text('Scolarité'), findsOneWidget);
    expect(find.textContaining('25'), findsWidgets);
  });

  testWidgets('picking a caisse composes the exact label the server matches on', (tester) async {
    PaymentSelection? captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                captured = await showPaymentMethodPicker(
                  context,
                  amount: 5000,
                  walletBalance: 0,
                  categories: const [PaymentCategory.jar, PaymentCategory.card],
                  jars: [_jar('7', 'Loyer', 25000)],
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await _continue(tester);

    expect(captured, isNotNull);
    // WalletService.JAR_METHOD_PREFIX — em dash, not a hyphen. A mismatch
    // here silently turns a jar debit into an "external" payment that moves
    // no money at all.
    expect(captured!.label, 'Caisse — Loyer');
    expect(captured!.jarId, '7');
    expect(captured!.isJar, isTrue);
    expect(captured!.isInternal, isTrue);
  });

  testWidgets('a caisse that cannot cover the amount is refused', (tester) async {
    await _open(tester, amount: 90000, jars: [_jar('1', 'Loyer', 2000)]);

    await tester.tap(find.text('Mes caisses'));
    await tester.pumpAndSettle();
    await _continue(tester);

    expect(find.text('La caisse « Loyer » ne couvre pas ce montant.'), findsOneWidget);
  });

  testWidgets('defaults to the tightest caisse that still covers the amount', (tester) async {
    PaymentSelection? captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                captured = await showPaymentMethodPicker(
                  context,
                  amount: 5000,
                  walletBalance: 0,
                  categories: const [PaymentCategory.jar],
                  jars: [
                    _jar('1', 'Voyage', 90000),
                    _jar('2', 'Courses', 6000),
                    _jar('3', 'Vide', 100),
                  ],
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _continue(tester);

    // Same instinct as reaching for the smallest note that covers the bill:
    // spend from Courses and leave Voyage intact.
    expect(captured!.label, 'Caisse — Courses');
  });
}
