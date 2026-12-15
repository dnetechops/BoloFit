import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Per user, on this phone: whether they connected Health, and when we last synced.
/// (iOS never reports read permission, so "connected" has to be remembered.)
class HealthSyncMark {
  const HealthSyncMark({required this.connected, this.lastSync});

  final bool connected;
  final DateTime? lastSync;
}

abstract interface class HealthSyncStore {
  Future<HealthSyncMark> read(int userId);
  Future<void> write(int userId, HealthSyncMark mark);
}

class SecureHealthSyncStore implements HealthSyncStore {
  SecureHealthSyncStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String _key(int userId) => 'health_sync.$userId';

  @override
  Future<HealthSyncMark> read(int userId) async {
    final v = await _storage.read(key: _key(userId));
    if (v == null) return const HealthSyncMark(connected: false);
    final [connected, last] = v.split('|');
    return HealthSyncMark(
      connected: connected == '1',
      lastSync: last.isEmpty ? null : DateTime.tryParse(last),
    );
  }

  @override
  Future<void> write(int userId, HealthSyncMark mark) => _storage.write(
    key: _key(userId),
    value:
        '${mark.connected ? 1 : 0}|${mark.lastSync?.toUtc().toIso8601String() ?? ''}',
  );
}

final healthSyncStoreProvider = Provider<HealthSyncStore>(
  (ref) => SecureHealthSyncStore(),
);
