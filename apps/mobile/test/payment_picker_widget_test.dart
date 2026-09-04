import 'package:easyexchange_mobile/core/theme/app_theme.dart';
import 'package:easyexchange_mobile/core/widgets/payment_method_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens the sheet from a host page, the way every real caller does.
Future<PaymentSelection?> _open(
  WidgetTester tester, {
  num amount = 12500,
  num walletBalance = 50000,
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
                walletBalance: walletBalance,
                categories: categories,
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
  testWidgets('renders every category the caller asked for', (tester) async {
    await _open(tester);

    // The sheet must actually be on screen — a zero-height or off-screen
    // sheet still "exists" in the tree, so assert visible geometry too.
    expect(find.text('Mobile Money'), findsOneWidget);
    expect(find.text('Carte bancaire'), findsOneWidget);
    expect(find.text('PayPal'), findsOneWidget);
    expect(find.text('Crypto'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);

    final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final cta = tester.getRect(find.text('Continuer'));
    expect(cta.height, greaterThan(0), reason: 'CTA collapsed to zero height');
    expect(cta.top, lessThan(screen), reason: 'sheet rendered below the fold');
  });

  testWidgets('dropping the wallet category hides it', (tester) async {
    await _open(tester, categories: const [
      PaymentCategory.mobileMoney,
      PaymentCategory.card,
    ]);

    expect(find.text('Mobile Money'), findsOneWidget);
    expect(find.text('Solde easyExchange'), findsNothing);
  });

  testWidgets('mobile money requires an operator before continuing', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Mobile Money'));
    await tester.pumpAndSettle();
    await _continue(tester);

    expect(find.text('Choisissez votre opérateur mobile money.'), findsOneWidget);
  });

  testWidgets('picking a card returns immediately with the right label', (tester) async {
    PaymentSelection? captured;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                captured = await showPaymentMethodPicker(context, amount: 1000, walletBalance: 0);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Carte bancaire'));
    await tester.pumpAndSettle();
    await _continue(tester);

    expect(captured, isNotNull);
    expect(captured!.label, 'Carte bancaire');
    expect(captured!.isWallet, isFalse);
  });

  testWidgets('rejects an invalid PayPal address', (tester) async {
    await _open(tester);

    await tester.tap(find.text('PayPal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'pas-un-email');
    await _continue(tester);

    expect(find.text('Entrez une adresse email PayPal valide.'), findsOneWidget);
  });

  testWidgets('crypto exposes all four assets and a deposit address', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Crypto'));
    await tester.pumpAndSettle();

    for (final id in ['BTC', 'ETH', 'USDT', 'USDC']) {
      expect(find.text(id), findsOneWidget, reason: 'missing $id tile');
    }
    // Bitcoin is selected by default; its address must be on screen to copy.
    expect(find.textContaining('bc1qxy2kgdygjrsqtzq'), findsOneWidget);
  });

  testWidgets('wallet is flagged when the balance cannot cover the amount', (tester) async {
    await _open(tester, amount: 90000, walletBalance: 1000);

    expect(find.text('Solde insuffisant'), findsWidgets);

    await _continue(tester);
    expect(find.text('Solde insuffisant pour régler ce montant.'), findsOneWidget);
  });

  testWidgets('operator search narrows the 37-entry list', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Mobile Money'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir un opérateur…'));
    await tester.pumpAndSettle();

    // The list is lazy, so only the first country's rows are built — Togo
    // leads the catalogue, and M-Pesa (28th) is far below the fold.
    expect(find.text('Flooz (Moov)'), findsOneWidget);
    expect(find.text('M-Pesa'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'kenya');
    await tester.pumpAndSettle();

    // Searching brings the Kenyan operators up and drops everything else.
    expect(find.textContaining('Kenya'), findsOneWidget);
    expect(find.text('M-Pesa'), findsOneWidget);
    expect(find.text('Airtel Money'), findsOneWidget);
    expect(find.text('Flooz (Moov)'), findsNothing);
  });
}
