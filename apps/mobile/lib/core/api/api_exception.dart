/// Error raised by [ApiClient] for any non-2xx response or transport failure.
class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.data});

  /// 0 when the request never reached the server (DNS, refused, timeout...).
  final int statusCode;
  final String message;
  final Object? data;

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkFailure => statusCode == 0;

  @override
  String toString() => message;
}
