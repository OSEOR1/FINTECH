/// An integration key a business account can issue to plug easyExchange
/// into its own checkout or POS.
///
/// The full [value] is only ever known at creation time — see
/// [ApiKeyCreated] — and the list endpoint returns [masked] instead. Keys
/// are business-account-only in the UI, even though the API doesn't
/// enforce that.
class ApiKey {
  final String id;
  final String label;
  final String masked;
  final bool active;
  final DateTime createdAt;

  const ApiKey({
    required this.id,
    required this.label,
    required this.masked,
    required this.active,
    required this.createdAt,
  });
}

/// The one-time reveal returned by `POST /api/api-keys/`.
///
/// [value] must be shown to the user right away — the backend hashes
/// nothing, but it never re-serves the plaintext once it has been listed.
class ApiKeyCreated {
  final String id;
  final String label;
  final String value;
  final DateTime createdAt;

  const ApiKeyCreated({
    required this.id,
    required this.label,
    required this.value,
    required this.createdAt,
  });
}
