import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../dashboard/presentation/today_controller.dart';
import '../data/health_source.dart';
import '../data/health_sync_repository.dart';
import '../data/health_sync_store.dart';
import '../domain/health_records.dart';
import '../../history/presentation/history_controller.dart';

class HealthSyncState {
  const HealthSyncState({
    this.availability,
    this.connected = false,
    this.syncing = false,
    this.lastSync,
    this.error,
  });

  /// Null until checked.
  final HealthAvailability? availability;
  final bool connected;
  final bool syncing;
  final DateTime? lastSync;
  final String? error;

  bool get canConnect =>
      availability != null &&
      availability != HealthAvailability.unsupported &&
      !connected;

  HealthSyncState copyWith({
    HealthAvailability? availability,
    bool? connected,
    bool? syncing,
    DateTime? lastSync,
    String? error,
    bool clearError = false,
  }) => HealthSyncState(
    availability: availability ?? this.availability,
    connected: connected ?? this.connected,
    syncing: syncing ?? this.syncing,
    lastSync: lastSync ?? this.lastSync,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Automatic syncs closer together than this are skipped (pull-to-refresh forces one).
const minSyncInterval = Duration(minutes: 5);

/// Reads Health data and uploads it. Runs on app open, on resume, after the
/// permission grant, and on pull-to-refresh. Read-only: never writes to Health.
class HealthSyncController extends Notifier<HealthSyncState> {
  HealthSource get _source => ref.read(healthSourceProvider);
  HealthSyncStore get _store => ref.read(healthSyncStoreProvider);
  int? _userId;

  /// Overridable clock for tests.
  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  @override
  HealthSyncState build() {
    _userId = ref.watch(currentUserProvider.select((u) => u?.id));
    if (_userId != null) Future.microtask(_start);
    return const HealthSyncState();
  }

  Future<void> _start() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final availability = await _source.availability();
      var mark = await _store.read(userId);
      if (mark.connected && availability == HealthAvailability.available) {
        // Android can tell us if the user revoked access in Settings.
        if (await _source.hasAccess() == false) {
          mark = HealthSyncMark(connected: false, lastSync: mark.lastSync);
          await _store.write(userId, mark);
        }
      }
      if (!ref.mounted || userId != _userId) return;
      state = state.copyWith(
        availability: availability,
        connected:
            mark.connected && availability == HealthAvailability.available,
        lastSync: mark.lastSync,
      );
      if (state.connected) await sync();
    } on Object catch (e) {
      debugPrint('health start: $e');
      if (ref.mounted) {
        state = state.copyWith(availability: HealthAvailability.unsupported);
      }
    }
  }

  /// "Connect" button: install Health Connect if needed, else ask for access.
  Future<void> connect() async {
    final userId = _userId;
    final availability = state.availability;
    if (userId == null || availability == null) return;
    if (availability == HealthAvailability.notInstalled ||
        availability == HealthAvailability.updateRequired) {
      await _source.openInstall();
      return;
    }
    final granted = await _source.requestAccess();
    if (!granted) {
      state = state.copyWith(
        error: 'No access given. You can allow it in ${_source.displayName}.',
      );
      return;
    }
    await _store.write(
      userId,
      HealthSyncMark(connected: true, lastSync: state.lastSync),
    );
    state = state.copyWith(connected: true, clearError: true);
    await sync(force: true);
  }

  /// Back from the Play Store / Settings: re-check, then sync if due.
  Future<void> onResume() async {
    if (!state.connected) return _start();
    await sync();
  }

  Future<void> sync({bool force = false}) async {
    final userId = _userId;
    if (userId == null || !state.connected || state.syncing) return;
    final now = HealthSyncController.now();
    final last = state.lastSync;
    final tooSoon = last != null && now.difference(last) < minSyncInterval;
    if (!force && tooSoon) return;

    state = state.copyWith(syncing: true, clearError: true);
    try {
      final w = syncWindow(now, last);
      final source = _source.source;
      final repo = ref.read(healthSyncRepositoryProvider);

      final metrics = await _source.dailyMetrics(w.from, w.to);
      final workouts = await _source.workouts(w.from, w.to);
      final sleep = mergeSleep(await _source.sleep(w.from, w.to))
          .where((s) => !s.end.isBefore(w.from))
          .toList();
      final body = await _source.body(w.from, w.to);

      if (metrics.isNotEmpty) await repo.dailyMetrics(source, metrics);
      if (workouts.isNotEmpty) await repo.workouts(source, workouts);
      if (sleep.isNotEmpty) await repo.sleep(source, sleep);
      if (body.isNotEmpty) await repo.body(source, body);

      await _store.write(
        userId,
        HealthSyncMark(connected: true, lastSync: now),
      );
      if (!ref.mounted || userId != _userId) return;
      state = state.copyWith(syncing: false, lastSync: now);
      ref.invalidate(todayProvider);
      invalidateHistory(ref);
    } on ApiException catch (e) {
      if (ref.mounted) state = state.copyWith(syncing: false, error: e.message);
    } on Object catch (e) {
      debugPrint('health sync: $e');
      if (ref.mounted) {
        state = state.copyWith(
          syncing: false,
          error: "Couldn't read ${_source.displayName}. Pull to retry.",
        );
      }
    }
  }
}

final healthSyncControllerProvider =
    NotifierProvider<HealthSyncController, HealthSyncState>(
      HealthSyncController.new,
    );
