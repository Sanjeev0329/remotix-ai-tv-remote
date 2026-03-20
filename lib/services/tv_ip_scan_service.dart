import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/tv_device.dart';
import '../utils/logger.dart';

/// Fallback discovery when mDNS is blocked on some routers/Android devices.
/// It scans the local /24 subnet by probing Samsung's HTTP API endpoint:
///   http://<ip>:8001/api/v2/
class TvIpScanService {
  TvIpScanService();

  Future<List<TvDevice>> scanSubnet({
    Duration timeoutPerHost = const Duration(milliseconds: 450),
    Duration overallTimeout = const Duration(seconds: 8),
    int port = 8001,
  }) async {
    final wifiIp = await _getLocalIpv4();
    if (wifiIp == null || wifiIp.isEmpty) return const [];

    final parts = wifiIp.split('.');
    if (parts.length != 4) return const [];

    final base = '${parts[0]}.${parts[1]}.${parts[2]}';
    final results = <String, TvDevice>{};

    final stopwatch = Stopwatch()..start();
    final futures = <Future<void>>[];

    // Limit concurrency so we don't overwhelm the device/network.
    const int concurrency = 32;
    final queue = StreamController<int>();

    Future<void> worker() async {
      await for (final host in queue.stream) {
        if (stopwatch.elapsed > overallTimeout) break;
        final ip = '$base.$host';
        try {
          final tv = await _probeSamsungApi(ip, port: port, timeout: timeoutPerHost);
          if (tv != null) {
            results[ip] = tv;
          }
        } catch (_) {}
      }
    }

    for (int i = 0; i < concurrency; i++) {
      futures.add(worker());
    }

    // Enqueue hosts 1..254 (skip .0 and .255)
    for (int host = 1; host <= 254; host++) {
      if (stopwatch.elapsed > overallTimeout) break;
      queue.add(host);
    }
    await queue.close();
    await Future.any([
      Future.wait(futures),
      Future.delayed(overallTimeout),
    ]);

    return results.values.toList();
  }

  /// Gets a local IPv4 without requiring location permissions (Android 10+).
  /// Prefers private ranges (192.168.x.x / 10.x.x.x / 172.16-31.x.x).
  Future<String?> _getLocalIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (_isPrivateIpv4(ip)) return ip;
        }
      }
    } catch (e, st) {
      AppLogger.e('Failed to get local IP', e, st);
    }
    return null;
  }

  bool _isPrivateIpv4(String ip) {
    if (ip.startsWith('192.168.')) return true;
    if (ip.startsWith('10.')) return true;
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final first = int.tryParse(parts[0]) ?? -1;
    final second = int.tryParse(parts[1]) ?? -1;
    return first == 172 && second >= 16 && second <= 31;
  }

  Future<TvDevice?> _probeSamsungApi(
    String ip, {
    required int port,
    required Duration timeout,
  }) async {
    final client = HttpClient();
    client.connectionTimeout = timeout;
    try {
      final uri = Uri.parse('http://$ip:$port/api/v2/');
      final req = await client.getUrl(uri).timeout(timeout);
      req.headers.add('Accept', 'application/json');
      final resp = await req.close().timeout(timeout);

      // Some TVs may not return 200 or JSON, but if the TCP connection
      // succeeded and the port is open, we still treat it as a TV.
      if (resp.statusCode != 200) {
        return TvDevice(
          id: ip,
          name: 'Samsung TV',
          ipAddress: ip,
          port: port,
        );
      }

      try {
        final body = await utf8.decodeStream(resp).timeout(timeout);
        final json = jsonDecode(body);
        if (json is Map) {
          // Typical response includes {"device": {"name": "...", ...}, ...}
          final device = json['device'];
          String name = 'Samsung TV';
          if (device is Map &&
              device['name'] is String &&
              (device['name'] as String).isNotEmpty) {
            name = device['name'] as String;
          }
          return TvDevice(
            id: ip,
            name: name,
            ipAddress: ip,
            port: port,
          );
        }
      } catch (_) {
        // Fall through to generic TV entry below.
      }

      return TvDevice(
        id: ip,
        name: 'Samsung TV',
        ipAddress: ip,
        port: port,
      );
    } on Exception catch (e) {
      AppLogger.d('Probe failed for $ip', e);
      return null;
    } finally {
      client.close(force: true);
    }
  }
}

