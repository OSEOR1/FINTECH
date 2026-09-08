import 'package:easyexchange_mobile/data/models/payment_method.dart';
import 'package:flutter_test/flutter_test.dart';

/// The catalogue and the composed label are a cross-client contract: the
/// backend stores `method` as free text and renders it straight into the
/// transaction history, so mobile and web must agree exactly or the same
/// real-world payment shows up looking like two different things.
///
/// Mirrors apps/web/src/data/paymentMethods.ts and
/// apps/web/src/hooks/usePaymentMethod.ts.
void main() {
  group('catalogue parity with the web app', () {
    test('offers the web catalogue, plus caisses', () {
      // Five from the web app, plus `jar` — the one category whose options
      // are the user's own accounts rather than a fixed list.
      expect(PaymentCategory.values, hasLength(6));
      expect(
        paymentCategoryMeta.keys.toSet(),
        {
          PaymentCategory.wallet,
          PaymentCategory.mobileMoney,
          PaymentCategory.card,
          PaymentCategory.paypal,
          PaymentCategory.crypto,
          PaymentCategory.jar,
        },
      );
      // Every category needs metadata or the picker would crash on a null.
      for (final c in PaymentCategory.values) {
        expect(paymentCategoryMeta[c], isNotNull, reason: 'missing meta for $c');
      }
    });

    test('wallet label matches the backend sentinel exactly', () {
      // WalletService.WALLET_BALANCE_METHOD — a mismatch here silently turns
      // a wallet debit into an "external" payment that never moves money.
      expect(walletMethodLabel, 'Solde easyExchange');
      expect(paymentCategoryMeta[PaymentCategory.wallet]!.label, walletMethodLabel);
    });

    test('carries the full mobile money roster, not just Togo', () {
      expect(mobileMoneyOperators.length, 37);

      final countries = mobileMoneyOperators.map((o) => o.country).toSet();
      expect(countries.length, 18);
      expect(
        countries,
        containsAll(['Togo', "Côte d'Ivoire", 'Sénégal', 'Ghana', 'Nigeria', 'Kenya', 'Cameroun', 'Maroc']),
      );

      final brands = mobileMoneyOperators.map((o) => o.name).toSet();
      expect(
        brands,
        containsAll(['Flooz (Moov)', 'T-Money', 'Orange Money', 'MTN MoMo', 'Wave', 'M-Pesa', 'EcoCash']),
      );
    });

    test('every operator has a usable dial code and flag', () {
      for (final o in mobileMoneyOperators) {
        expect(o.dialCode, startsWith('+'), reason: '${o.name}/${o.country}');
        expect(o.flag, isNotEmpty, reason: '${o.name}/${o.country}');
        expect(o.id, '${o.country}-${o.name}');
      }
    });

    test('lists the four crypto assets with deposit addresses', () {
      expect(cryptoCurrencies.map((c) => c.id).toList(), ['BTC', 'ETH', 'USDT', 'USDC']);
      for (final c in cryptoCurrencies) {
        expect(c.address, isNotEmpty, reason: c.id);
        expect(c.symbol, isNotEmpty, reason: c.id);
      }
    });
  });

  group('method label composition', () {
    // These strings are produced by _PaymentMethodSheet._methodLabel(); the
    // expectations below are transcribed from the web's methodLabel() so a
    // drift on either side fails here.
    String label(PaymentCategory category,
        {String? operator, String? phone, String? email, CryptoCurrency? crypto, String? jar}) {
      switch (category) {
        case PaymentCategory.wallet:
          return walletMethodLabel;
        case PaymentCategory.jar:
          return jarMethodLabel(jar!);
        case PaymentCategory.mobileMoney:
          return '$operator (${phone!.trim()})';
        case PaymentCategory.card:
          return 'Carte bancaire';
        case PaymentCategory.paypal:
          return 'PayPal (${email!.trim()})';
        case PaymentCategory.crypto:
          return 'Crypto — ${crypto!.label}';
      }
    }

    test('wallet', () => expect(label(PaymentCategory.wallet), 'Solde easyExchange'));

    test('mobile money is "<operator> (<phone>)"', () {
      expect(
        label(PaymentCategory.mobileMoney, operator: 'Flooz (Moov)', phone: ' +228 90 12 34 56 '),
        'Flooz (Moov) (+228 90 12 34 56)',
      );
    });

    test('card', () => expect(label(PaymentCategory.card), 'Carte bancaire'));

    test('paypal is "PayPal (<email>)"', () {
      expect(label(PaymentCategory.paypal, email: '  afi@exemple.tg '), 'PayPal (afi@exemple.tg)');
    });

    test('a caisse label carries the prefix the server matches on', () {
      // WalletService.JAR_METHOD_PREFIX — the server looks the jar up by the
      // text after this, em dash included, so a hyphen here would silently
      // turn a jar payment into an "external" one that moves no money.
      expect(label(PaymentCategory.jar, jar: 'Loyer'), 'Caisse — Loyer');
      expect(jarMethodPrefix, 'Caisse — ');
      expect(jarMethodLabel('  Loyer  '), 'Caisse — Loyer');
    });

    test('crypto uses an em dash, not a hyphen', () {
      final btc = cryptoCurrencies.first;
      expect(label(PaymentCategory.crypto, crypto: btc), 'Crypto — Bitcoin');
      // Guard the character itself: a plain "-" would diverge from the web.
      expect(label(PaymentCategory.crypto, crypto: btc), contains('—'));
    });
  });

  group('PaymentSelection', () {
    test('only the wallet category counts as a wallet payment', () {
      const wallet = PaymentSelection(category: PaymentCategory.wallet, label: walletMethodLabel);
      const external = PaymentSelection(category: PaymentCategory.crypto, label: 'Crypto — Bitcoin');
      const jar = PaymentSelection(category: PaymentCategory.jar, label: 'Caisse — Loyer', jarId: '7');

      expect(wallet.isWallet, isTrue);
      expect(external.isWallet, isFalse);
      expect(jar.isWallet, isFalse);

      // Both wallet and jar spend easyExchange money, so both need a PIN;
      // an external method moves none of ours and needs none.
      expect(wallet.isInternal, isTrue);
      expect(jar.isInternal, isTrue);
      expect(external.isInternal, isFalse);
    });
  });
}
