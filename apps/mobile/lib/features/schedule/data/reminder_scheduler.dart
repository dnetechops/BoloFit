import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder_plan.dart';

/// OS-level local notifications for schedules. Tests use a fake.
abstract class ReminderScheduler {
  /// Whether the OS lets us post notifications. Never prompts.
  Future<bool> permissionGranted();

  /// Asks the OS once (Android 13+, iOS). Returns the result.
  Future<bool> requestPermission();

  /// Cancels everything this app scheduled, then schedules [reminders]
  /// in [timezone] (IANA). Idempotent: safe to call after every change.
  Future<void> replaceAll(
    List<PlannedReminder> reminders, {
    required String timezone,
  });

  Future<void> cancelAll();

  /// Routes to open when the user taps a reminder (also the one that
  /// launched the app, emitted on first use).
  Stream<String> get taps;
}

/// No-op for platforms without local notifications (web demo, desktop).
class NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<bool> permissionGranted() async => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> replaceAll(
    List<PlannedReminder> reminders, {
    required String timezone,
  }) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Stream<String> get taps => const Stream.empty();
}

class LocalNotificationsScheduler implements ReminderScheduler {
  LocalNotificationsScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();
  Future<void>? _ready;

  static const _channel = AndroidNotificationDetails(
    'reminders',
    'Reminders',
    channelDescription: 'Meal, workout, water and sleep reminders you set.',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  Future<void> _init() => _ready ??= () async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Ask only when the user turns a reminder on, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => _tap(r.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      // Let listeners attach before the launch tap is delivered.
      scheduleMicrotask(() => _tap(launch!.notificationResponse?.payload));
    }
  }();

  void _tap(String? payload) {
    if (payload != null && payload.startsWith('/')) _taps.add(payload);
  }

  @override
  Stream<String> get taps => _taps.stream;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> permissionGranted() async {
    await _init();
    if (Platform.isAndroid) {
      return await _android?.areNotificationsEnabled() ?? false;
    }
    if (Platform.isIOS) {
      return (await _ios?.checkPermissions())?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (Platform.isAndroid) {
      return await _android?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<void> replaceAll(
    List<PlannedReminder> reminders, {
    required String timezone,
  }) async {
    await _init();
    tz.setLocalLocation(_location(timezone));
    await _plugin.cancelAll();
    for (final r in reminders) {
      final at = nextInstance(r, tz.TZDateTime.now(tz.local));
      // A one-off that slipped past its day (clock moved on) is dropped.
      final day = r.startDay;
      if (r.once &&
          (day == null ||
              at.year != day.year ||
              at.month != day.month ||
              at.day != day.day)) {
        continue;
      }
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          android: _channel,
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact: no SCHEDULE_EXACT_ALARM permission; may fire a few minutes late.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: r.once
            ? null
            : r.weekday == null
            ? DateTimeComponents.time
            : DateTimeComponents.dayOfWeekAndTime,
        payload: PlannedReminder.route,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAll();
  }

  static tz.Location _location(String name) {
    try {
      return tz.getLocation(name);
    } on Object {
      return tz.UTC;
    }
  }
}

/// First moment at or after [now] (and on or after [r]'s startDay) that matches
/// [r]'s weekday (if any) and time.
tz.TZDateTime nextInstance(PlannedReminder r, tz.TZDateTime now) {
  final start = r.startDay;
  if (start != null) {
    final from = tz.TZDateTime(
      now.location,
      start.year,
      start.month,
      start.day,
    );
    if (from.isAfter(now)) now = from;
  }
  // Build each candidate from the calendar date (not +24h) so DST shifts
  // keep the wall-clock time.
  for (var i = 0; i <= 8; i++) {
    final t = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + i,
      r.hour,
      r.minute,
    );
    if (t.isBefore(now)) continue;
    if (r.weekday == null || t.weekday == r.weekday) return t;
  }
  throw StateError('unreachable');
}

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
    return NoopReminderScheduler();
  }
  return LocalNotificationsScheduler();
});
