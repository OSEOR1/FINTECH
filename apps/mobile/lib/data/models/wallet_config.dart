/// Fees and limits, as served by `GET /api/config/`.
///
/// These used to be hardcoded in four places at once — backend constants,
/// the app's mock data, a screen-level const, and a literal string in French
/// copy. Changing the fee on the server left the app quoting the old one and
/// charging the new one. There is now one source, and it is the server.
class WalletConfig {
  final num transferFee;
  final num withdrawalFee;

  /// Null means "no ceiling at this KYC level".
  final num? dailyOutboundCap;
  final num? dailyInboundCap;
  final int kycLevel;

  const WalletConfig({
    required this.transferFee,
    required this.withdrawalFee,
    required this.dailyOutboundCap,
    required this.dailyInboundCap,
    required this.kycLevel,
  });

  /// Used before the first fetch lands, and if the endpoint is unreachable.
  /// The numbers match the server's current defaults; the point of the
  /// endpoint is that they stop being the app's opinion.
  static const fallback = WalletConfig(
    transferFee: 250,
    withdrawalFee: 100,
    dailyOutboundCap: 50000,
    dailyInboundCap: 50000,
    kycLevel: 1,
  );
}
