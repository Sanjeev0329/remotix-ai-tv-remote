import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tv_device.dart';

/// Persists TV information so we can auto-reconnect and show recent TVs.
class TvPrefsService {
  static const _kLastTvIp = 'last_tv_ip';
  static const _kLastTvName = 'last_tv_name';
  static const _kLastTvPort = 'last_tv_port';

  // List of known TVs (JSON-encoded).
  static const _kKnownTvs = 'known_tvs';

  Future<void> saveLastTv(TvDevice device) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastTvIp, device.ipAddress);
    await prefs.setString(_kLastTvName, device.name);
    await prefs.setInt(_kLastTvPort, device.port);
  }

  Future<TvDevice?> loadLastTv() async {
    final prefs = await SharedPreferences.getInstance();
    final ip = prefs.getString(_kLastTvIp);
    if (ip == null || ip.isEmpty) return null;
    final name = prefs.getString(_kLastTvName) ?? 'Samsung TV';
    final port = prefs.getInt(_kLastTvPort) ?? 8001;
    return TvDevice(id: ip, name: name, ipAddress: ip, port: port);
  }

  Future<void> clearLastTv() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLastTvIp);
    await prefs.remove(_kLastTvName);
    await prefs.remove(_kLastTvPort);
  }

  /// Save the list of known TVs (discovered or manually added).
  Future<void> saveKnownTvs(List<TvDevice> devices) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList = devices
        .map((d) => {
              'id': d.id,
              'name': d.name,
              'ip': d.ipAddress,
              'port': d.port,
            })
        .toList();
    await prefs.setString(_kKnownTvs, jsonEncode(jsonList));
  }

  /// Load the list of known TVs saved previously.
  Future<List<TvDevice>> loadKnownTvs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kKnownTvs);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) {
            final map = Map<String, dynamic>.from(m);
            final ip = (map['ip'] as String?) ?? '';
            if (ip.isEmpty) return null;
            return TvDevice(
              id: (map['id'] as String?) ?? ip,
              name: (map['name'] as String?) ?? 'Samsung TV',
              ipAddress: ip,
              port: (map['port'] as int?) ?? 8001,
            );
          })
          .whereType<TvDevice>()
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

