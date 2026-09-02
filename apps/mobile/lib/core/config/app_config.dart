/// Build-time configuration.
///
/// Override either value at run/build time with `--dart-define`, e.g.
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8001/api
///   flutter run --dart-define=USE_MOCK_DATA=true
class AppConfig {
  const AppConfig._();

  /// Base URL of the Spring Boot API, including the `/api` prefix and no
  /// trailing slash. Defaults to the port declared in the backend's
  /// `application.properties` (`server.port=8001`).
  ///
  /// Note for Android emulators: `localhost` points at the emulator itself,
  /// so pass `--dart-define=API_BASE_URL=http://10.0.2.2:8001/api` there.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8001/api',
  );

  /// When true the app runs entirely off [MockAppRepository] and never
  /// touches the network — the behaviour the app shipped with, kept so the
  /// UI can still be worked on while the backend is unavailable.
  static const bool useMockData = bool.fromEnvironment('USE_MOCK_DATA');
}
