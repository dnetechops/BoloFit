import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../domain/health_records.dart';

enum HealthAvailability {
  /// Web, desktop: no health store.
  unsupported,

  /// Android without the Health Connect app (Android 13 and lower).
  notInstalled,

  /// Health Connect is there but too old.
  updateRequired,
  available,
}

/// The phone's health store, read-only. Tests use a fake.
abstract class HealthSource {
  HealthSourceId get source;

  /// "Apple Health" / "Health Connect", for copy.
  String get displayName;

  Future<HealthAvailability> availability();

  /// Opens the Play Store page of Health Connect.
  Future<void> openInstall();

  /// Shows the OS permission sheet. True if the user went through it
  /// (iOS never says whether reads were allowed).
  Future<bool> requestAccess();

  /// Android: whether every read permission is granted. iOS: null (unknowable).
  Future<bool?> hasAccess();

  Future<List<DailyMetric>> dailyMetrics(DateTime from, DateTime to);

  Future<List<WorkoutRecord>> workouts(DateTime from, DateTime to);

  Future<List<SleepSample>> sleep(DateTime from, DateTime to);
}

class UnsupportedHealthSource implements HealthSource {
  @override
  HealthSourceId get source => 'healthkit';
  @override
  String get displayName => 'Health';
  @override
  Future<HealthAvailability> availability() async =>
      HealthAvailability.unsupported;
  @override
  Future<void> openInstall() async {}
  @override
  Future<bool> requestAccess() async => false;
  @override
  Future<bool?> hasAccess() async => false;
  @override
  Future<List<DailyMetric>> dailyMetrics(DateTime from, DateTime to) async =>
      const [];
  @override
  Future<List<WorkoutRecord>> workouts(DateTime from, DateTime to) async =>
      const [];
  @override
  Future<List<SleepSample>> sleep(DateTime from, DateTime to) async => const [];
}

/// HealthKit (iOS) / Health Connect (Android) via the `health` plugin.
/// Reads only: steps, active energy, sleep, workouts.
class PluginHealthSource implements HealthSource {
  PluginHealthSource([Health? health]) : _health = health ?? Health();

  final Health _health;
  Future<void>? _configured;

  Future<void> _ready() => _configured ??= _health.configure();

  bool get _ios => Platform.isIOS;

  @override
  HealthSourceId get source => _ios ? 'healthkit' : 'health_connect';

  @override
  String get displayName => _ios ? 'Apple Health' : 'Health Connect';

  List<HealthDataType> get _sleepTypes => _ios
      ? const [
          HealthDataType.SLEEP_ASLEEP,
          HealthDataType.SLEEP_LIGHT,
          HealthDataType.SLEEP_DEEP,
          HealthDataType.SLEEP_REM,
        ]
      : const [HealthDataType.SLEEP_SESSION];

  /// Exactly what we read. Each maps to one Health Connect READ_* permission
  /// declared in AndroidManifest.xml.
  List<HealthDataType> get _types => [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.WORKOUT,
    ..._sleepTypes,
  ];

  List<HealthDataAccess> get _read => [
    for (final _ in _types) HealthDataAccess.READ,
  ];

  @override
  Future<HealthAvailability> availability() async {
    if (_ios) return HealthAvailability.available;
    await _ready();
    return switch (await _health.getHealthConnectSdkStatus()) {
      HealthConnectSdkStatus.sdkAvailable => HealthAvailability.available,
      HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
        HealthAvailability.updateRequired,
      _ => HealthAvailability.notInstalled,
    };
  }

  @override
  Future<void> openInstall() async {
    await _ready();
    await _health.installHealthConnect();
  }

  @override
  Future<bool> requestAccess() async {
    await _ready();
    return _health.requestAuthorization(_types, permissions: _read);
  }

  @override
  Future<bool?> hasAccess() async {
    await _ready();
    if (_ios) return null;
    return _health.hasPermissions(_types, permissions: _read);
  }

  @override
  Future<List<DailyMetric>> dailyMetrics(DateTime from, DateTime to) async {
    await _ready();
    final out = <DailyMetric>[];
    for (final day in daysBetween(from, to)) {
      final next = DateTime(day.year, day.month, day.day + 1);
      final end = next.isAfter(to) ? to : next;
      if (!end.isAfter(day)) continue;
      final steps = await _orNull(
        () => _health.getTotalStepsInInterval(day, end),
      );
      final kcal = await _orNull(() async {
        final points = await _health.getHealthIntervalDataFromTypes(
          startDate: day,
          endDate: end,
          types: const [HealthDataType.ACTIVE_ENERGY_BURNED],
          interval: end.difference(day).inSeconds,
        );
        if (points.isEmpty) return null;
        return points.fold<double>(
          0,
          (sum, p) =>
              sum + (p.value as NumericHealthValue).numericValue.toDouble(),
        );
      });
      out.add(DailyMetric(day: day, steps: steps, activeKcal: kcal));
    }
    return out;
  }

  @override
  Future<List<WorkoutRecord>> workouts(DateTime from, DateTime to) async {
    await _ready();
    final points = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.WORKOUT],
      startTime: from,
      endTime: to,
    );
    return [
      for (final p in _health.removeDuplicates(points))
        if (p.value case final WorkoutHealthValue w)
          WorkoutRecord(
            externalId: p.uuid,
            name: workoutName(w.workoutActivityType.name),
            start: p.dateFrom,
            end: p.dateTo,
            distanceKm: switch ((w.totalDistance, w.totalDistanceUnit)) {
              (final int m, HealthDataUnit.METER || null) => m / 1000,
              _ => null,
            },
          ),
    ];
  }

  @override
  Future<List<SleepSample>> sleep(DateTime from, DateTime to) async {
    await _ready();
    // A night that ends inside the window may start before it.
    final points = await _health.getHealthDataFromTypes(
      types: _sleepTypes,
      startTime: from.subtract(const Duration(hours: 18)),
      endTime: to,
    );
    return [
      for (final p in _health.removeDuplicates(points))
        SleepSample(id: p.uuid, start: p.dateFrom, end: p.dateTo),
    ];
  }

  /// One missing permission (Android throws) must not sink the whole sync.
  static Future<T?> _orNull<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on Object catch (e) {
      debugPrint('health read skipped: $e');
      return null;
    }
  }
}

final healthSourceProvider = Provider<HealthSource>((ref) {
  if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
    return UnsupportedHealthSource();
  }
  return PluginHealthSource();
});
