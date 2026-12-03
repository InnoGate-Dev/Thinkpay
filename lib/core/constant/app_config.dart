/// Centralised application configuration.
/// Set API_BASE_URL at build time to point to the backend reachable by the device.
class AppConfig {
  AppConfig._();

  // ── API ─────────────────────────────────────────────────────────────────────
  /// Base URL including the versioned prefix.
  /// Change this to your production / staging URL before releasing.
  /// Example for a physical phone on the development PC's Wi-Fi:
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.8:8080/api/v1
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.10:8080/api/v1',
  );
}
