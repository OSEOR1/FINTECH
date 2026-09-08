/// Two-letter badge text derived from a name or a slug.
///
/// Exists because `value.substring(0, 2)` was scattered across four screens
/// against strings the user types in — a one-character provider ("X") threw
/// a RangeError and took the whole Factures page down with it.
String initialsOf(String value, {String fallback = '??'}) {
  final cleaned = value.trim();
  if (cleaned.isEmpty) return fallback;

  // A multi-word name gives up its initials; a single word gives its first
  // two letters. "Compte principal" reads better as CP than as CO.
  final words = cleaned.split(RegExp(r'[\s\-_]+')).where((w) => w.isNotEmpty).toList();
  if (words.length >= 2) {
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  final word = words.isEmpty ? cleaned : words.first;
  return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
}

/// Prefix used to build a transaction reference from a provider name.
/// Same defensive reasoning as [initialsOf], mirroring the server's rule.
String refPrefixOf(String value, {String fallback = 'INV'}) {
  final cleaned = value.trim();
  if (cleaned.isEmpty) return fallback;
  return (cleaned.length >= 4 ? cleaned.substring(0, 4) : cleaned).toUpperCase();
}
