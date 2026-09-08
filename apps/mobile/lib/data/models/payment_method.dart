import 'package:flutter/material.dart';

/// Every direct payment method available across the app.
///
/// [wallet] (paying from the easyExchange balance itself) only makes sense
/// where there is a balance to draw from — invoices — so screens that don't
/// need it simply leave it out of the category list they pass in.
///
/// Mirrors `apps/web/src/data/paymentMethods.ts` so both clients offer the
/// same choices and, crucially, compose the *same* label string: the
/// backend stores `method` as free text and echoes it into the transaction
/// history, so a mismatch would show up as two different-looking entries
/// for the same real-world payment.
/// [jar] is the odd one out: its options are not a fixed catalogue but the
/// user's own caisses, each with its own balance. It only appears on screens
/// that pass it in *and* where the user actually has one.
enum PaymentCategory { wallet, jar, mobileMoney, card, paypal, crypto }

class PaymentCategoryMeta {
  const PaymentCategoryMeta({
    required this.id,
    required this.label,
    required this.desc,
    required this.icon,
    required this.colorKey,
  });

  final PaymentCategory id;
  final String label;
  final String desc;
  final IconData icon;
  final String colorKey;
}

const Map<PaymentCategory, PaymentCategoryMeta> paymentCategoryMeta = {
  PaymentCategory.wallet: PaymentCategoryMeta(
    id: PaymentCategory.wallet,
    label: 'Solde easyExchange',
    desc: 'Utiliser votre solde',
    icon: Icons.account_balance_wallet_outlined,
    colorKey: 'brand',
  ),
  PaymentCategory.jar: PaymentCategoryMeta(
    id: PaymentCategory.jar,
    label: 'Mes caisses',
    desc: 'Payer depuis une enveloppe',
    icon: Icons.savings_outlined,
    colorKey: 'emerald',
  ),
  PaymentCategory.mobileMoney: PaymentCategoryMeta(
    id: PaymentCategory.mobileMoney,
    label: 'Mobile Money',
    desc: 'Flooz, Orange Money, M-Pesa...',
    icon: Icons.smartphone_outlined,
    colorKey: 'amber',
  ),
  PaymentCategory.card: PaymentCategoryMeta(
    id: PaymentCategory.card,
    label: 'Carte bancaire',
    desc: 'Visa, Mastercard',
    icon: Icons.credit_card_outlined,
    colorKey: 'indigo',
  ),
  PaymentCategory.paypal: PaymentCategoryMeta(
    id: PaymentCategory.paypal,
    label: 'PayPal',
    desc: 'Compte PayPal',
    icon: Icons.account_balance_outlined,
    colorKey: 'sky',
  ),
  PaymentCategory.crypto: PaymentCategoryMeta(
    id: PaymentCategory.crypto,
    label: 'Crypto',
    desc: 'BTC, ETH, USDT, USDC',
    icon: Icons.currency_bitcoin_rounded,
    colorKey: 'emerald',
  ),
};

/// The server sentinel meaning "debit the internal balance".
/// Must match `WalletService.WALLET_BALANCE_METHOD` byte-for-byte.
const String walletMethodLabel = 'Solde easyExchange';

/// Prefix the server uses to recognise "pay out of this caisse".
/// Must match `WalletService.JAR_METHOD_PREFIX` byte-for-byte, em dash
/// included — the server looks the jar up by the text after it.
const String jarMethodPrefix = 'Caisse — ';

/// The single string the API stores for a payment out of [jar].
String jarMethodLabel(String jarLabel) => '$jarMethodPrefix${jarLabel.trim()}';

class CryptoCurrency {
  const CryptoCurrency({
    required this.id,
    required this.label,
    required this.symbol,
    required this.address,
    required this.colorKey,
  });

  final String id;
  final String label;
  final String symbol;

  /// Deposit address shown to the user. Demo values, same as the web app —
  /// there is no real custody wallet behind this yet.
  final String address;
  final String colorKey;
}

const List<CryptoCurrency> cryptoCurrencies = [
  CryptoCurrency(
    id: 'BTC',
    label: 'Bitcoin',
    symbol: '₿',
    address: 'bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh',
    colorKey: 'amber',
  ),
  CryptoCurrency(
    id: 'ETH',
    label: 'Ethereum',
    symbol: 'Ξ',
    address: '0x71C7656EC7ab88b098defB751B7401B5f6d8976',
    colorKey: 'indigo',
  ),
  CryptoCurrency(
    id: 'USDT',
    label: 'USDT (Tether)',
    symbol: '₮',
    address: 'TXYZbQ2JZ8k3d4hR9vN1sMcW7pL5eK6tGh4a2',
    colorKey: 'emerald',
  ),
  CryptoCurrency(
    id: 'USDC',
    label: 'USD Coin',
    symbol: '\$',
    address: '0x4B0d8B3aA0f6c9e2B7a1D5f83C6e1b9A0c1f2A9',
    colorKey: 'sky',
  ),
];

enum Region { west, east, central, south, north }

extension RegionLabel on Region {
  String get label => switch (this) {
        Region.west => 'Afrique de l\'Ouest',
        Region.east => 'Afrique de l\'Est',
        Region.central => 'Afrique centrale',
        Region.south => 'Afrique australe',
        Region.north => 'Afrique du Nord',
      };
}

class MobileMoneyOperator {
  const MobileMoneyOperator({
    required this.name,
    required this.country,
    required this.flag,
    required this.dialCode,
    required this.region,
    required this.colorKey,
  });

  final String name;
  final String country;
  final String flag;
  final String dialCode;
  final Region region;
  final String colorKey;

  /// Same composite id the web app uses, so logs line up across clients.
  String get id => '$country-$name';
}

/// Tile colour per brand. Keys mirror the web's BRAND_STYLE map; anything
/// unlisted falls back to a neutral tile.
const Map<String, String> _brandColorKey = {
  'Flooz (Moov)': 'amber',
  'T-Money': 'sky',
  'Orange Money': 'amber',
  'MTN MoMo': 'amber',
  'Moov Money': 'brand',
  'Wave': 'cyan',
  'Free Money': 'rose',
  'AirtelTigo Money': 'rose',
  'Airtel Money': 'rose',
  'Vodafone Cash': 'rose',
  'OPay': 'emerald',
  'PalmPay': 'indigo',
  'M-Pesa': 'emerald',
  'EcoCash': 'emerald',
  'Africell Money': 'indigo',
};

MobileMoneyOperator _op(String name, String country, String flag, String dialCode, Region region) =>
    MobileMoneyOperator(
      name: name,
      country: country,
      flag: flag,
      dialCode: dialCode,
      region: region,
      colorKey: _brandColorKey[name] ?? 'brand',
    );

/// A broad (not exhaustive) list of the mobile money services actually used
/// across Africa — the goal is that whichever country/operator someone is
/// on, they find it here instead of only Togo's three. Real telecom APIs
/// aren't available to us, so choosing one plus a phone number drives the
/// same internal-ledger recharge/transfer as every other method.
final List<MobileMoneyOperator> mobileMoneyOperators = [
  _op('Flooz (Moov)', 'Togo', '🇹🇬', '+228', Region.west),
  _op('T-Money', 'Togo', '🇹🇬', '+228', Region.west),
  _op('Orange Money', "Côte d'Ivoire", '🇨🇮', '+225', Region.west),
  _op('MTN MoMo', "Côte d'Ivoire", '🇨🇮', '+225', Region.west),
  _op('Moov Money', "Côte d'Ivoire", '🇨🇮', '+225', Region.west),
  _op('Wave', "Côte d'Ivoire", '🇨🇮', '+225', Region.west),
  _op('Orange Money', 'Sénégal', '🇸🇳', '+221', Region.west),
  _op('Wave', 'Sénégal', '🇸🇳', '+221', Region.west),
  _op('Free Money', 'Sénégal', '🇸🇳', '+221', Region.west),
  _op('MTN MoMo', 'Ghana', '🇬🇭', '+233', Region.west),
  _op('AirtelTigo Money', 'Ghana', '🇬🇭', '+233', Region.west),
  _op('Vodafone Cash', 'Ghana', '🇬🇭', '+233', Region.west),
  _op('OPay', 'Nigeria', '🇳🇬', '+234', Region.west),
  _op('PalmPay', 'Nigeria', '🇳🇬', '+234', Region.west),
  _op('MTN MoMo', 'Nigeria', '🇳🇬', '+234', Region.west),
  _op('Orange Money', 'Burkina Faso', '🇧🇫', '+226', Region.west),
  _op('Moov Money', 'Burkina Faso', '🇧🇫', '+226', Region.west),
  _op('Orange Money', 'Mali', '🇲🇱', '+223', Region.west),
  _op('Moov Money', 'Mali', '🇲🇱', '+223', Region.west),
  _op('MTN MoMo', 'Bénin', '🇧🇯', '+229', Region.west),
  _op('Moov Money', 'Bénin', '🇧🇯', '+229', Region.west),
  _op('Orange Money', 'Niger', '🇳🇪', '+227', Region.west),
  _op('Moov Money', 'Niger', '🇳🇪', '+227', Region.west),
  _op('Orange Money', 'Guinée', '🇬🇳', '+224', Region.west),
  _op('MTN MoMo', 'Guinée', '🇬🇳', '+224', Region.west),
  _op('Orange Money', 'Sierra Leone', '🇸🇱', '+232', Region.west),
  _op('Africell Money', 'Sierra Leone', '🇸🇱', '+232', Region.west),
  _op('M-Pesa', 'Kenya', '🇰🇪', '+254', Region.east),
  _op('Airtel Money', 'Kenya', '🇰🇪', '+254', Region.east),
  _op('M-Pesa', 'Tanzanie', '🇹🇿', '+255', Region.east),
  _op('MTN MoMo', 'Ouganda', '🇺🇬', '+256', Region.east),
  _op('Airtel Money', 'Ouganda', '🇺🇬', '+256', Region.east),
  _op('MTN MoMo', 'Rwanda', '🇷🇼', '+250', Region.east),
  _op('MTN MoMo', 'Cameroun', '🇨🇲', '+237', Region.central),
  _op('Orange Money', 'Cameroun', '🇨🇲', '+237', Region.central),
  _op('EcoCash', 'Zimbabwe', '🇿🇼', '+263', Region.south),
  _op('Orange Money', 'Maroc', '🇲🇦', '+212', Region.north),
];

/// What the user picked, resolved down to the single string the API stores.
class PaymentSelection {
  const PaymentSelection({required this.category, required this.label, this.jarId});

  final PaymentCategory category;

  /// Composed exactly like the web's `usePaymentMethod.methodLabel()`.
  final String label;

  /// Set only for [PaymentCategory.jar] — which caisse to debit.
  final String? jarId;

  bool get isWallet => category == PaymentCategory.wallet;

  bool get isJar => category == PaymentCategory.jar;

  /// True when the money comes out of an easyExchange balance rather than
  /// an outside source. Both of those need a PIN; the external ones don't.
  bool get isInternal => isWallet || isJar;
}
