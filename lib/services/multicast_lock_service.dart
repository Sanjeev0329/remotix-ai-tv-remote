import 'package:flutter/services.dart';

/// Acquires a Wi-Fi multicast lock on Android for reliable mDNS.
/// No-op on other platforms.
class MulticastLockService {
  static const MethodChannel _channel = MethodChannel('samsung_tv_remote/multicast');

  Future<void> acquire() async {
    try {
      await _channel.invokeMethod('acquire');
    } catch (_) {
      // ignore
    }
  }

  Future<void> release() async {
    try {
      await _channel.invokeMethod('release');
    } catch (_) {
      // ignore
    }
  }
}

