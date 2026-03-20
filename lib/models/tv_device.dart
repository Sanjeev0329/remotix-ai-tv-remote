import 'dart:convert';

/// Represents a discovered Samsung Smart TV on the local network.
class TvDevice {
  const TvDevice({
    required this.id,
    required this.name,
    required this.ipAddress,
    this.port = 8001,
  });

  /// Unique identifier (e.g. from mDNS or IP).
  final String id;

  /// Friendly name (e.g. "Living Room TV").
  final String name;

  /// IP address of the TV on the local network.
  final String ipAddress;

  /// WebSocket port (default 8001 for Samsung remote API).
  final int port;

  String get wsUrl {
    final nameEncoded = base64Encode(utf8.encode('Samsung Flutter Remote'));
    return 'ws://$ipAddress:$port/api/v2/channels/samsung.remote.control?name=$nameEncoded';
  }

  TvDevice copyWith({
    String? id,
    String? name,
    String? ipAddress,
    int? port,
  }) {
    return TvDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TvDevice &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          ipAddress == other.ipAddress;

  @override
  int get hashCode => Object.hash(id, ipAddress);

  @override
  String toString() => 'TvDevice(id: $id, name: $name, ip: $ipAddress)';
}
