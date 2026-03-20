import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/connection_state.dart';
import '../models/remote_command.dart';
import '../models/tv_device.dart';
import '../services/remote_service.dart';
import '../services/tv_discovery_service.dart';
import '../services/tv_ip_scan_service.dart';
import '../services/tv_prefs_service.dart';
import '../services/multicast_lock_service.dart';

/// Provider for TV discovery, connection, and remote control (MVVM ViewModel layer).
class TvRemoteProvider with ChangeNotifier {
  TvRemoteProvider() {
    _connectionSub = _remoteService.connectionState.listen((state) {
      _connectionState = state;
      notifyListeners();
    });
    _initAutoReconnect();
  }

  final RemoteService _remoteService = RemoteService();
  final TvDiscoveryService _discoveryService = TvDiscoveryService();
  final TvIpScanService _ipScanService = TvIpScanService();
  final TvPrefsService _prefsService = TvPrefsService();
  final MulticastLockService _multicastLockService = MulticastLockService();

  StreamSubscription<RemoteConnectionState>? _connectionSub;

  List<TvDevice> _discoveredTvs = [];
  bool _isScanning = false;
  String? _scanError;
  RemoteConnectionState _connectionState = const RemoteConnectionState();
  bool _isAutoReconnecting = false;

  bool get isAutoReconnecting => _isAutoReconnecting;

  List<TvDevice> get discoveredTvs => List.unmodifiable(_discoveredTvs);
  bool get isScanning => _isScanning;
  String? get scanError => _scanError;
  RemoteConnectionState get connectionState => _connectionState;
  TvDevice? get currentDevice => _remoteService.currentDevice;
  RemoteService get remoteService => _remoteService;
  bool get isConnected => _connectionState.isConnected;

  /// Start discovering Samsung TVs on the network.
  Future<void> startDiscovery() async {
    if (_isScanning) return;
    _isScanning = true;
    _scanError = null;
    notifyListeners();

    // Start from any TVs already known from preferences plus in-memory list,
    // so that even if network discovery fails we still show saved TVs.
    final existing = <String, TvDevice>{
      for (final tv in _discoveredTvs) tv.ipAddress: tv,
    };
    try {
      final known = await _prefsService.loadKnownTvs();
      for (final tv in known) {
        existing[tv.ipAddress] = tv;
      }
      _discoveredTvs = existing.values.toList();
      notifyListeners();
    } catch (_) {
      // Ignore persistence issues; fall back to in-memory list only.
    }

    try {
      await _multicastLockService.acquire();

      // Run mDNS discovery and subnet scan in parallel, then merge results.
      final List<TvDevice> mdnsResults = [];
      final List<TvDevice> subnetResults = [];
      String? mdnsError;
      String? subnetError;

      await Future.wait([
        () async {
          try {
            mdnsResults.addAll(
              await _discoveryService.discoverTvsWithTimeout(
                timeout: const Duration(seconds: 6),
              ),
            );
          } catch (e) {
            mdnsError = e.toString();
          }
        }(),
        () async {
          try {
            subnetResults.addAll(
              await _ipScanService.scanSubnet(
                overallTimeout: const Duration(seconds: 10),
                timeoutPerHost: const Duration(milliseconds: 550),
                port: 8001,
              ),
            );
          } catch (e) {
            subnetError = e.toString();
          }
        }(),
      ]);

      final Map<String, TvDevice> merged = Map<String, TvDevice>.from(existing);
      for (final tv in mdnsResults) {
        merged[tv.ipAddress] = tv;
      }
      for (final tv in subnetResults) {
        merged[tv.ipAddress] = tv;
      }
      _discoveredTvs = merged.values.toList();

      // Persist the merged list so it's available on next launch.
      await _prefsService.saveKnownTvs(_discoveredTvs);

      if (_discoveredTvs.isEmpty) {
        if (mdnsError != null || subnetError != null) {
          _scanError = 'Discovery failed: '
              '${mdnsError != null ? 'mDNS: $mdnsError. ' : ''}'
              '${subnetError != null ? 'Subnet scan: $subnetError.' : ''}';
        } else {
          _scanError =
              'No Samsung TVs found. Ensure the TV is on and on the same WiFi. '
              'Some routers block discovery—try adding by IP.';
        }
      }
    } catch (e) {
      _scanError = e.toString();
    } finally {
      await _multicastLockService.release();
      _isScanning = false;
      notifyListeners();
    }
  }

  /// Connect to the selected TV.
  Future<void> connectToTv(TvDevice device) async {
    await _remoteService.connect(device);
    if (_connectionState.isConnected) {
      await _prefsService.saveLastTv(device);

       // Ensure connected TV is included in known list.
       if (!_discoveredTvs.any((t) => t.ipAddress == device.ipAddress)) {
         _discoveredTvs = [device, ..._discoveredTvs];
         await _prefsService.saveKnownTvs(_discoveredTvs);
         notifyListeners();
       }
    }
  }

  /// Disconnect from current TV.
  Future<void> disconnect() async {
    await _remoteService.disconnect();
  }

  Future<void> _initAutoReconnect() async {
    // Load any previously known TVs so the list isn't empty on launch.
    final known = await _prefsService.loadKnownTvs();
    if (known.isNotEmpty) {
      _discoveredTvs = known;
      notifyListeners();
    }

    final last = await _prefsService.loadLastTv();
    if (last == null) return;
    _isAutoReconnecting = true;
    notifyListeners();
    try {
      await connectToTv(last);
    } finally {
      _isAutoReconnecting = false;
      notifyListeners();
    }
  }

  /// Send a remote key command.
  void sendCommand(RemoteCommand command) {
    _remoteService.sendCommand(command);
  }

  /// Add a TV manually by IP (for when discovery doesn't find it).
  void addManualTv(String ip, {String name = 'Samsung TV', int port = 8001}) {
    final trimmed = ip.trim();
    if (trimmed.isEmpty) return;
    final device = TvDevice(
      id: 'manual_$trimmed',
      name: name,
      ipAddress: trimmed,
      port: port,
    );
    if (!_discoveredTvs.any((t) => t.ipAddress == trimmed)) {
      _discoveredTvs = [device, ..._discoveredTvs];
      _prefsService.saveKnownTvs(_discoveredTvs);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _connectionSub?.cancel();
    _remoteService.dispose();
    super.dispose();
  }
}
