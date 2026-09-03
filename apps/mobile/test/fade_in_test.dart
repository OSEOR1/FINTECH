import 'package:easyexchange_mobile/core/widgets/fade_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads the opacity currently applied to [text] by its enclosing [FadeIn].
double _opacityOf(WidgetTester tester, String text) {
  final opacity = tester.widget<Opacity>(
    find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('fades from transparent to fully opaque', (tester) async {
    await tester.pumpWidget(_host(const FadeIn(child: Text('bonjour'))));

    expect(_opacityOf(tester, 'bonjour'), 0.0);

    await tester.pump(const Duration(milliseconds: 160));
    final midway = _opacityOf(tester, 'bonjour');
    expect(midway, greaterThan(0.0));
    expect(midway, lessThan(1.0));

    await tester.pumpAndSettle();
    expect(_opacityOf(tester, 'bonjour'), 1.0);
  });

  testWidgets('staggered children start in order', (tester) async {
    await tester.pumpWidget(_host(
      Column(
        children: [
          FadeIn.staggered(index: 0, child: const Text('premier')),
          FadeIn.staggered(index: 4, child: const Text('dernier')),
        ],
      ),
    ));

    // The first child is already animating while the later one still waits
    // out its delay — that difference is the whole point of the stagger.
    await tester.pump(const Duration(milliseconds: 120));
    expect(_opacityOf(tester, 'premier'), greaterThan(_opacityOf(tester, 'dernier')));

    await tester.pumpAndSettle();
    expect(_opacityOf(tester, 'premier'), 1.0);
    expect(_opacityOf(tester, 'dernier'), 1.0);
  });

  testWidgets('caps the stagger so long lists still appear promptly', (tester) async {
    await tester.pumpWidget(_host(FadeIn.staggered(index: 99, child: const Text('tardif'))));

    // Without the cap, index 99 would wait ~5.4s before even starting. The
    // first pump lets the (capped) delay elapse and calls forward(); the
    // controller only produces values from the following frame, hence two.
    await tester.pump(AppMotion.maxStagger);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacityOf(tester, 'tardif'), greaterThan(0.0));

    await tester.pumpAndSettle();
    expect(_opacityOf(tester, 'tardif'), 1.0);
  });

  testWidgets('does not restart when an ancestor rebuilds', (tester) async {
    // AppState notifies on every refresh; re-running entrances on each
    // notification would make the screen flicker after every action.
    final notifier = ValueNotifier<int>(0);
    addTearDown(notifier.dispose);

    await tester.pumpWidget(_host(
      ValueListenableBuilder<int>(
        valueListenable: notifier,
        builder: (context, value, _) => FadeIn(child: Text('solde $value')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(_opacityOf(tester, 'solde 0'), 1.0);

    notifier.value = 1;
    await tester.pump();
    expect(_opacityOf(tester, 'solde 1'), 1.0);
  });
}
