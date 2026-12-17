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

  /// A smart scale's weight and body fat, one row per local day.
  Future<List<BodyDay>> body(DateTime from, DateTime to);

  /// OS permission sheet for the vitals types only. Asked when the user turns
  /// vitals on (after consent), never at connect.
  Future<bool> requestVitalsAccess();

  /// SpO2, breathing rate, temperature, blood pressure, glucose. Only read
  /// while the user's vitals consent is on.
  Future<List<VitalSample>> vitals(DateTime from, DateTime to);

  /// Android: asks Health Connect for "read in the background" (asked right
  /// after the main sheet). iOS: nothing to ask; true.
  Future<bool> requestBackgroundAccess();

  /// Whether a background run may read now (Android permission; iOS true).
  Future<bool> canReadInBackground();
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
  @override
  Future<List<BodyDay>> body(DateTime from, DateTime to) async => const [];
  @override
  Future<bool> requestVitalsAccess() async => false;
  @override
  Future<bool> requestBackgroundAccess() async => false;
  @override
  Future<bool> canReadInBackground() async => false;
  @override
  Future<List<VitalSample>> vitals(DateTime from, DateTime to) async =>
      const [];
}

/// HealthKit (iOS) / Health Connect (Android) via the `health` plugin.
/// Reads only: activity (steps, energy, distance, floors), heart (resting,
/// average, HRV), sleep, workouts, and a scale's weight and body fat.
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

  HealthDataType get _distance => _ios
      ? HealthDataType.DISTANCE_WALKING_RUNNING
      : HealthDataType.DISTANCE_DELTA;

  /// HealthKit only has SDNN, Health Connect only RMSSD.
  HealthDataType get _hrv => _ios
      ? HealthDataType.HEART_RATE_VARIABILITY_SDNN
      : HealthDataType.HEART_RATE_VARIABILITY_RMSSD;

  /// Exactly what we read. Each maps to one Health Connect READ_* permission
  /// declared in AndroidManifest.xml (and is listed in Info.plist's purpose).
  List<HealthDataType> get _types => [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    _distance,
    HealthDataType.FLIGHTS_CLIMBED,
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    _hrv,
    HealthDataType.WEIGHT,
    HealthDataType.BODY_FAT_PERCENTAGE,
    HealthDataType.WORKOUT,
    ..._sleepTypes,
  ];

  List<HealthDataAccess> get _read => [
    for (final _ in _types) HealthDataAccess.READ,
  ];

  /// Read only with the user's vitals consent; asked for separately.
  static const _vitalTypes = [
    HealthDataType.BLOOD_OXYGEN,
    HealthDataType.RESPIRATORY_RATE,
    HealthDataType.BODY_TEMPERATURE,
    HealthDataType.BLOOD_PRESSURE_SYSTOLIC,
    HealthDataType.BLOOD_PRESSURE_DIASTOLIC,
    HealthDataType.BLOOD_GLUCOSE,
  ];

  @override
  Future<bool> requestBackgroundAccess() async {
    if (_ios) return true;
    await _ready();
    if (!await _health.isHealthDataInBackgroundAvailable()) return false;
    if (await _health.isHealthDataInBackgroundAuthorized()) return true;
    return _health.requestHealthDataInBackgroundAuthorization();
  }

  @override
  Future<bool> canReadInBackground() async {
    if (_ios) return true;
    await _ready();
    return _health.isHealthDataInBackgroundAuthorized();
  }

  @override
  Future<bool> requestVitalsAccess() async {
    await _ready();
    return _health.requestAuthorization(
      _vitalTypes,
      permissions: [for (final _ in _vitalTypes) HealthDataAccess.READ],
    );
  }

  @override
  Future<List<VitalSample>> vitals(DateTime from, DateTime to) async {
    await _ready();
    Future<List<NumericSample>> read(HealthDataType t) async =>
        await _samples(t, from, to) ?? const [];
    return [
      ...dailyAverages('spo2', await read(HealthDataType.BLOOD_OXYGEN)),
      ...dailyAverages(
        'resp_rate',
        await read(HealthDataType.RESPIRATORY_RATE),
      ),
      ...spotReadings('body_temp', await read(HealthDataType.BODY_TEMPERATURE)),
      ...pairBloodPressure(
        await read(HealthDataType.BLOOD_PRESSURE_SYSTOLIC),
        await read(HealthDataType.BLOOD_PRESSURE_DIASTOLIC),
      ),
      ...spotReadings('glucose', await read(HealthDataType.BLOOD_GLUCOSE)),
    ];
  }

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
    // Health Connect has no per-day aggregate for these three: read the raw
    // records once for the window and group them by day here.
    final floorsByDay = _ios
        ? const <DateTime, double>{}
        : await _byDay(HealthDataType.FLIGHTS_CLIMBED, from, to, DayAgg.sum);
    final restingByDay = _ios
        ? const <DateTime, double>{}
        : await _byDay(
            HealthDataType.RESTING_HEART_RATE,
            from,
            to,
            DayAgg.average,
          );
    final hrvByDay = _ios
        ? const <DateTime, double>{}
        : await _byDay(_hrv, from, to, DayAgg.average);

    final out = <DailyMetric>[];
    for (final day in daysBetween(from, to)) {
      final next = DateTime(day.year, day.month, day.day + 1);
      final end = next.isAfter(to) ? to : next;
      if (!end.isAfter(day)) continue;
      // Interval reads de-duplicate phone + watch on both platforms.
      Future<double?> over(HealthDataType t) => _interval(t, day, end);
      final metric = DailyMetric(
        day: day,
        steps: await _orNull(() => _health.getTotalStepsInInterval(day, end)),
        activeKcal: await over(HealthDataType.ACTIVE_ENERGY_BURNED),
        distanceKm: switch (await over(_distance)) {
          null => null,
          final m => m / 1000,
        },
        floors:
            (_ios
                    ? await over(HealthDataType.FLIGHTS_CLIMBED)
                    : floorsByDay[day])
                ?.round(),
        restingHr:
            (_ios
                    ? await over(HealthDataType.RESTING_HEART_RATE)
                    : restingByDay[day])
                ?.round(),
        avgHr: (await over(HealthDataType.HEART_RATE))?.round(),
        hrvMs: _ios ? await over(_hrv) : hrvByDay[day],
      );
      if (!metric.isEmpty) out.add(metric);
    }
    return out;
  }

  /// The sum (counts) or average (heart) of [type] over one interval.
  Future<double?> _interval(
    HealthDataType type,
    DateTime start,
    DateTime end,
  ) => _orNull(() async {
    final points = await _health.getHealthIntervalDataFromTypes(
      startDate: start,
      endDate: end,
      types: [type],
      interval: end.difference(start).inSeconds,
    );
    if (points.isEmpty) return null;
    return points.fold<double>(0, (sum, p) => sum + _num(p));
  });

  Future<Map<DateTime, double>> _byDay(
    HealthDataType type,
    DateTime from,
    DateTime to,
    DayAgg agg,
  ) async => aggregateByDay(await _samples(type, from, to) ?? const [], agg);

  Future<List<NumericSample>?> _samples(
    HealthDataType type,
    DateTime from,
    DateTime to,
  ) => _orNull(() async {
    final points = await _health.getHealthDataFromTypes(
      types: [type],
      startTime: from,
      endTime: to,
    );
    return [
      for (final p in _health.removeDuplicates(points))
        if (p.value is NumericHealthValue) NumericSample(p.dateFrom, _num(p)),
    ];
  });

  static double _num(HealthDataPoint p) =>
      (p.value as NumericHealthValue).numericValue.toDouble();

  @override
  Future<List<BodyDay>> body(DateTime from, DateTime to) async {
    await _ready();
    return dailyBody(
      weightKg: await _samples(HealthDataType.WEIGHT, from, to) ?? const [],
      bodyFat:
          await _samples(HealthDataType.BODY_FAT_PERCENTAGE, from, to) ??
          const [],
    );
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
