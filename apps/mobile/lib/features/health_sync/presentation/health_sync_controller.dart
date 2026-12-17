import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../dashboard/presentation/today_controller.dart';
import '../data/background_sync.dart';
import '../data/health_source.dart';
import '../data/health_sync_repository.dart';
import '../data/health_sync_runner.dart';
import '../data/health_sync_store.dart';
import '../../history/presentation/history_controller.dart';

class HealthSyncState {
  const HealthSyncState({
    this.availability,
    this.connected = false,
    this.syncing = false,
    this.lastSync,
    this.error,
    this.vitals = false,
  });

  /// Null until checked.
  final HealthAvailability? availability;
  final bool connected;
  final bool syncing;
  final DateTime? lastSync;
  final String? error;

  /// Vitals consent is on for this phone: they are read and uploaded too.
  final bool vitals;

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
    bool? vitals,
  }) => HealthSyncState(
    availability: availability ?? this.availability,
    connected: connected ?? this.connected,
    syncing: syncing ?? this.syncing,
    lastSync: lastSync ?? this.lastSync,
    error: clearError ? null : (error ?? this.error),
    vitals: vitals ?? this.vitals,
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
    if (_userId != null) {
      Future.microtask(_start);
    } else {
      // Signed out: the next person on this phone must not be synced.
      Future.microtask(_disableBackground);
    }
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
          mark = mark.copyWith(connected: false);
          await _store.write(userId, mark);
        }
      }
      if (!ref.mounted || userId != _userId) return;
      state = state.copyWith(
        availability: availability,
        connected:
            mark.connected && availability == HealthAvailability.available,
        lastSync: mark.lastSync,
        vitals: mark.vitals,
      );
      if (state.connected) {
        await _enableBackground();
        await sync();
      }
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
      HealthSyncMark(
        connected: true,
        lastSync: state.lastSync,
        vitals: state.vitals,
      ),
    );
    state = state.copyWith(connected: true, clearError: true);
    // Android asks once more, for "read in the background"; saying no keeps
    // syncing on open and resume.
    await _source.requestBackgroundAccess();
    await _enableBackground();
    await sync(force: true);
  }

  Future<void> _enableBackground() async {
    try {
      await ref.read(backgroundSyncProvider).enable();
    } on Object catch (e) {
      debugPrint('background sync enable: ${e.runtimeType}');
    }
  }

  Future<void> _disableBackground() async {
    try {
      await ref.read(backgroundSyncProvider).disable();
    } on Object catch (e) {
      debugPrint('background sync disable: ${e.runtimeType}');
    }
  }

  /// Back from the Play Store / Settings: re-check, then sync if due.
  Future<void> onResume() async {
    if (!state.connected) return _start();
    await sync();
  }

  /// After the user gives vitals consent: ask the OS for the vitals types,
  /// remember it on this phone, then read them now if Health is connected.
  Future<void> enableVitals() async {
    final userId = _userId;
    if (userId == null) return;
    if (state.connected) await _source.requestVitalsAccess();
    state = state.copyWith(vitals: true);
    final mark = await _store.read(userId);
    await _store.write(userId, mark.copyWith(vitals: true));
    if (state.connected) await sync(force: true);
  }

  /// After the user withdraws vitals consent: stop reading them.
  Future<void> disableVitals() async {
    final userId = _userId;
    if (userId == null) return;
    state = state.copyWith(vitals: false);
    final mark = await _store.read(userId);
    await _store.write(userId, mark.copyWith(vitals: false));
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
      final vitals = await HealthSyncRunner(
        source: _source,
        repo: ref.read(healthSyncRepositoryProvider),
        store: _store,
      ).run(userId: userId, now: now, last: last, vitals: state.vitals);
      if (!ref.mounted || userId != _userId) return;
      state = state.copyWith(syncing: false, lastSync: now, vitals: vitals);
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
