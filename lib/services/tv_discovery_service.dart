import 'dart:async';

import 'package:multicast_dns/multicast_dns.dart';

import '../models/tv_device.dart';
import '../core/constants/api_constants.dart';
import '../utils/logger.dart';

/// Discovers Samsung Smart TVs on the local network using mDNS (Bonjour).
/// Samsung TVs advertise _samsungms._tcp service.
class TvDiscoveryService {
  MDnsClient? _client;
  bool _isDiscovering = false;

  /// Discovers Samsung TVs on the network. Returns a broadcast stream of [TvDevice].
  /// Call [stopDiscovery] when done.
  Stream<TvDevice> discoverTvs() async* {
    if (_isDiscovering) return;
    _isDiscovering = true;
    _client = MDnsClient();

    try {
      await _client!.start();
      const String serviceType = '_samsungms._tcp.local';
      await for (final PtrResourceRecord ptr in _client!.lookup<PtrResourceRecord>(
        ResourceRecordQuery.serverPointer(serviceType),
      )) {
        await for (final SrvResourceRecord srv in _client!.lookup<SrvResourceRecord>(
          ResourceRecordQuery.service(ptr.domainName),
        )) {
          final host = srv.target.trimRight();
          final port = srv.port;
          String ip = '';
          if (host.isNotEmpty) {
            try {
              await for (final IPAddressResourceRecord addr in _client!.lookup<IPAddressResourceRecord>(
                ResourceRecordQuery.addressIPv4(host),
              )) {
                ip = addr.address.address;
                break;
              }
            } catch (_) {}
          }
          if (ip.isNotEmpty) {
            final name = ptr.domainName.split('.').isNotEmpty
                ? ptr.domainName.split('.').first
                : 'Samsung TV';
            yield TvDevice(
              id: ip,
              name: name.isEmpty ? 'Samsung TV ($ip)' : name,
              ipAddress: ip,
              port: port > 0 ? port : ApiConstants.wsPort,
            );
          }
        }
      }
    } on Exception catch (e, st) {
      AppLogger.e('mDNS discovery error', e, st);
    } finally {
      stopDiscovery();
    }
  }

  /// Run discovery for [timeout], collect all unique TVs and return.
  Future<List<TvDevice>> discoverTvsWithTimeout({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final tvs = <String, TvDevice>{};
    final completer = Completer<void>();
    final sub = discoverTvs().listen(
      (tv) => tvs[tv.ipAddress] = tv,
      onError: (e) => AppLogger.e('Discovery stream error', e),
      onDone: () => completer.complete(),
    );
    await Future.any([completer.future, Future.delayed(timeout)]);
    await sub.cancel();
    stopDiscovery();
    return tvs.values.toList();
  }

  /// Stops mDNS client and discovery.
  void stopDiscovery() {
    _isDiscovering = false;
    _client?.stop();
    _client = null;
  }
}
