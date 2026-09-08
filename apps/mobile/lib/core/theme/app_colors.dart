import 'package:flutter/material.dart';

/// Color tokens mirrored from the web app's Tailwind config
/// (apps/web/tailwind.config.js) so both clients share one visual identity.
class AppColors {
  AppColors._();

  // Brand (primary blue)
  static const brand50 = Color(0xFFEEF1FD);
  static const brand100 = Color(0xFFDDE3FB);
  static const brand200 = Color(0xFFB8C4F6);
  static const brand300 = Color(0xFF8FA0F0);
  static const brand400 = Color(0xFF5C72E6);
  static const brand500 = Color(0xFF3A4DDB);
  static const brand600 = Color(0xFF2C3EC7);
  static const brand700 = Color(0xFF2532A3);
  static const brand800 = Color(0xFF1F2A80);
  static const brand900 = Color(0xFF1C2666);

  // Neutrals (Tailwind slate)
  static const slate50 = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate900 = Color(0xFF0F172A);

  // Semantic
  static const emerald50 = Color(0xFFECFDF5);
  static const emerald600 = Color(0xFF059669);
  static const rose50 = Color(0xFFFFF1F2);
  /// Border weight for a warning surface — rose50 alone has no edge.
  static const rose200 = Color(0xFFFECDD3);
  static const rose500 = Color(0xFFF43F5E);
  static const rose600 = Color(0xFFE11D48);
  static const amber50 = Color(0xFFFFFBEB);
  static const amber600 = Color(0xFFD97706);
  static const amber700 = Color(0xFFB45309);
  static const sky50 = Color(0xFFF0F9FF);
  static const sky700 = Color(0xFF0369A1);
  static const indigo50 = Color(0xFFEEF2FF);
  static const indigo700 = Color(0xFF4338CA);
  static const cyan50 = Color(0xFFECFEFF);
  static const cyan700 = Color(0xFF0E7490);

  /// Named tile palette used for service/category icons, keyed the same way
  /// as the web app's colorKey (amber, sky, emerald, rose, indigo, cyan, brand).
  static (Color bg, Color fg) tile(String key) {
    switch (key) {
      case 'amber':
        return (amber50, amber700);
      case 'sky':
        return (sky50, sky700);
      case 'emerald':
        return (emerald50, emerald600);
      case 'rose':
        return (rose50, rose600);
      case 'indigo':
        return (indigo50, indigo700);
      case 'cyan':
        return (cyan50, cyan700);
      // Neutral tile, for rows that are bookkeeping rather than a category
      // of their own — a fee, an internal move.
      case 'slate':
        return (slate100, slate600);
      case 'brand':
      default:
        return (brand50, brand600);
    }
  }
}
