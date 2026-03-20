import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/connection_state.dart';
import '../models/remote_command.dart';
import '../models/tv_device.dart';
import '../utils/logger.dart';

/// Handles WebSocket connection to Samsung TV and sends remote control commands.
class RemoteService {
  RemoteService();

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final _connectionStateController = StreamController<RemoteConnectionState>.broadcast();
  TvDevice? _currentDevice;
  bool _closed = false;
  bool _isReconnecting = false;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;

  /// Stream of connection state updates.
  Stream<RemoteConnectionState> get connectionState => _connectionStateController.stream;

  /// Currently connected TV, or null.
  TvDevice? get currentDevice => _currentDevice;

  /// Whether the WebSocket is open.
  bool get isConnected => _channel != null;

  bool get isReconnecting => _isReconnecting;

  /// Connect to the given [TvDevice]. Updates [connectionState].
  Future<void> connect(TvDevice device) async {
    if (_channel != null) await disconnect();
    _closed = false;
    _currentDevice = device;
    _reconnectTimer?.cancel();
    _reconnectAttempt = 0;
    _emit(const RemoteConnectionState(status: ConnectionStatus.connecting, message: 'Connecting...'));

    try {
      final uri = Uri.parse(device.wsUrl);
      _channel = WebSocketChannel.connect(uri);
      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
        cancelOnError: false,
      );
      // Give the connection a moment to establish; TV may send welcome message.
      await Future.delayed(const Duration(milliseconds: 800));
      if (_closed) return;
      _emit(const RemoteConnectionState(status: ConnectionStatus.connected, message: 'Connected'));
    } catch (e, st) {
      AppLogger.e('Connect failed', e, st);
      _emit(RemoteConnectionState(
        status: ConnectionStatus.failed,
        error: e.toString(),
      ));
      await _disconnectInternal(emitState: false);
      _scheduleReconnect();
    }
  }

  void _onMessage(dynamic data) {
    try {
      if (data is String) {
        final json = jsonDecode(data) as Map<String, dynamic>?;
        if (json != null && json['event'] == 'ms.channel.connect') {
          _emit(RemoteConnectionState(status: ConnectionStatus.connected, message: 'Connected'));
        }
      }
    } catch (_) {}
  }

  void _onError(dynamic error) {
    AppLogger.e('WebSocket error', error);
    _emit(RemoteConnectionState(status: ConnectionStatus.error, error: error.toString()));
    _scheduleReconnect();
  }

  void _onDone() {
    if (!_closed) {
      _emit(RemoteConnectionState(status: ConnectionStatus.disconnected, message: 'Disconnected'));
      _scheduleReconnect();
    }
    _cleanup();
  }

  void _emit(RemoteConnectionState state) {
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(state);
    }
  }

  void _cleanup() {
    _subscription?.cancel();
    _subscription = null;
    _channel = null;
  }

  /// Send a remote key command to the TV.
  void sendCommand(RemoteCommand command) {
    final ch = _channel;
    if (ch == null) {
      AppLogger.d('Cannot send command: not connected');
      return;
    }
    try {
      final payload = jsonEncode(command.toJson());
      ch.sink.add(payload);
      AppLogger.d('Sent: ${command.key}');
    } catch (e, st) {
      AppLogger.e('Send failed', e, st);
      _emit(RemoteConnectionState(status: ConnectionStatus.error, error: e.toString()));
    }
  }

  /// Send text input (e.g. for search fields).
  void sendText(String text) {
    final ch = _channel;
    if (ch == null) {
      AppLogger.d('Cannot send text: not connected');
      return;
    }
    final payload = jsonEncode({
      'method': 'ms.remote.control',
      'params': {
        'Cmd': 'Type',
        'DataOfCmd': text,
        'Option': 'false',
        'TypeOfRemote': 'SendInputString',
      },
    });
    ch.sink.add(payload);
  }

  /// Launch an app on the TV via HTTP API (works on most Tizen TVs).
  Future<void> launchApp(String appId) async {
    final device = _currentDevice;
    if (device == null) return;
    final client = HttpClient();
    try {
      final uri = Uri.parse('http://${device.ipAddress}:${device.port}/api/v2/applications/$appId');
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 3));
      await req.close().timeout(const Duration(seconds: 3));
    } catch (e, st) {
      AppLogger.e('Launch app failed', e, st);
    } finally {
      client.close(force: true);
    }
  }

  void _scheduleReconnect() {
    if (_closed) return;
    final device = _currentDevice;
    if (device == null) return;
    if (_isReconnecting) return;
    _isReconnecting = true;
    _reconnectAttempt++;
    final delay = Duration(seconds: (_reconnectAttempt.clamp(1, 8)));
    _emit(RemoteConnectionState(
      status: ConnectionStatus.connecting,
      message: 'Reconnecting in ${delay.inSeconds}s...',
    ));
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () async {
      _isReconnecting = false;
      await connect(device);
    });
  }

  /// Disconnect and release resources.
  Future<void> disconnect() async {
    _closed = true;
    _isReconnecting = false;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _disconnectInternal(emitState: true);
  }

  Future<void> _disconnectInternal({required bool emitState}) async {
    _subscription?.cancel();
    _subscription = null;
    _isReconnecting = false;
    _reconnectAttempt = 0;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _currentDevice = null;
    if (emitState) {
      _emit(const RemoteConnectionState(status: ConnectionStatus.disconnected));
    }
  }

  /// Dispose the service and close streams.
  void dispose() {
    disconnect();
    _connectionStateController.close();
  }
}
