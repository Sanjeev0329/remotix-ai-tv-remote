/// Represents the current WebSocket connection state to the TV.
enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  failed,
  error,
}

/// Immutable state for TV remote connection.
class RemoteConnectionState {
  const RemoteConnectionState({
    this.status = ConnectionStatus.disconnected,
    this.message,
    this.error,
  });

  final ConnectionStatus status;
  final String? message;
  final String? error;

  bool get isConnected => status == ConnectionStatus.connected;
  bool get isConnecting => status == ConnectionStatus.connecting;
  bool get hasError => status == ConnectionStatus.failed || status == ConnectionStatus.error;

  RemoteConnectionState copyWith({
    ConnectionStatus? status,
    String? message,
    String? error,
  }) {
    return RemoteConnectionState(
      status: status ?? this.status,
      message: message ?? this.message,
      error: error ?? this.error,
    );
  }
}
