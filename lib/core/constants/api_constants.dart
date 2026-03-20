/// API and network constants for Samsung TV WebSocket Remote Control.
class ApiConstants {
  ApiConstants._();

  /// WebSocket path for Samsung remote control (Tizen 2016+).
  static const String remoteControlPath =
      '/api/v2/channels/samsung.remote.control';

  /// Default WebSocket port for Samsung TV remote API.
  static const int wsPort = 8001;

  /// mDNS service type for discovering Samsung Smart TVs.
  /// Samsung TVs advertise themselves with this service type.
  static const String samsungTvServiceType = '_samsungms._tcp';

  /// App name sent to TV (used in connection handshake).
  static const String appName = 'SamsungRemoteApp';

  /// Connection timeout in seconds.
  static const int connectionTimeoutSeconds = 10;

  /// Default WebSocket scheme.
  static const String wsScheme = 'ws';
}
