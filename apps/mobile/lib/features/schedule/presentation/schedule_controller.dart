import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/config/clock.dart';
import '../../../core/config/device_timezone.dart';
import '../../dashboard/domain/dashboard.dart';
import '../../dashboard/presentation/today_controller.dart';
import '../data/reminder_scheduler.dart';
import '../data/schedule_repository.dart';
import '../domain/reminder_plan.dart';
import '../domain/schedule.dart';
import '../domain/smart_skip.dart';

/// Whether the OS lets us show reminders. Invalidated after asking.
final notificationsAllowedProvider = FutureProvider<bool>(
  (ref) => ref.watch(reminderSchedulerProvider).permissionGranted(),
  retry: (_, _) => null,
);

/// The user's schedules, kept in step with the phone's local notifications.
///
/// Reminders are local: the server stores schedules, the phone fires them.
/// Every change re-plans all reminders (cheap, idempotent, no drift).
/// Smart reminders: Today's data changing (a log, an edit, a health sync,
/// coming back to the app) also re-plans, skipping today's reminders that
/// are already done.
class ScheduleController extends AsyncNotifier<List<Schedule>> {
  ScheduleRepository get _repo => ref.read(scheduleRepositoryProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);

  @override
  Future<List<Schedule>> build() async {
    // user id when signed in, 0 when signed out, null while restoring.
    final userId = ref.watch(
      sessionProvider.select(
        (s) => switch (s) {
          SignedIn(:final user) => user.id,
          SignedOut() => 0,
          SessionRestoring() => null,
        },
      ),
    );
    if (userId == null) return const [];
    if (userId != 0) {
      ref.listen<AsyncValue<Dashboard>>(todayProvider, (_, next) {
        // Only once the list has loaded: an empty list would cancel everything.
        if (next.hasValue && state.hasValue) _sync(_current);
      });
    }
    if (userId == 0) {
      // Signed out: the next person on this phone must not get these.
      await _guard(_scheduler.cancelAll);
      return const [];
    }
    final list = await _repo.list();
    await _sync(list);
    return list;
  }

  Future<void> add(ScheduleInput input) async {
    final created = await _repo.create(input);
    await _set([..._current, created], askPermission: true);
  }

  Future<void> edit(int id, ScheduleInput input) async {
    final updated = await _repo.update(id, input.toJson());
    await _set(_replace(updated), askPermission: updated.active);
  }

  Future<void> setActive(int id, bool active) async {
    final updated = await _repo.update(id, {'active': active});
    await _set(_replace(updated), askPermission: active);
  }

  Future<void> remove(int id) async {
    await _repo.delete(id);
    await _set([..._current.where((s) => s.id != id)]);
  }

  /// From the "notifications are off" banner.
  Future<bool> enableNotifications() async {
    final granted = await _scheduler.requestPermission();
    ref.invalidate(notificationsAllowedProvider);
    if (granted) await _sync(_current);
    return granted;
  }

  List<Schedule> get _current => state.value ?? const [];

  List<Schedule> _replace(Schedule s) => [
    for (final x in _current) x.id == s.id ? s : x,
  ];

  Future<void> _set(List<Schedule> list, {bool askPermission = false}) async {
    final sorted = sortSchedules(list);
    state = AsyncData(sorted);
    if (askPermission && sorted.any((s) => s.canRemind)) {
      await _guard(() async {
        if (!await _scheduler.permissionGranted()) {
          await _scheduler.requestPermission();
          ref.invalidate(notificationsAllowedProvider);
        }
      });
    }
    await _sync(sorted);
  }

  Future<void> _queue = Future.value();

  /// Re-plans every reminder, one plan at a time (the last one wins).
  /// A plugin failure must not break the list.
  Future<void> _sync(List<Schedule> list) =>
      _queue = _queue.then((_) => _guard(() => _plan(list)));

  Future<void> _plan(List<Schedule> list) async {
    if (!await _scheduler.permissionGranted()) return;
    final tz = await ref.read(deviceTimezoneProvider.future);
    final now = ref.read(clockProvider)();
    final today = ref.read(todayProvider).value;
    final plan = planReminders(
      list,
      now: now,
      doneToday: doneToday(list, today, now),
    );
    await _scheduler.replaceAll(plan.reminders, timezone: tz);
  }

  Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } on Object catch (e) {
      debugPrint('reminders: $e');
    }
  }
}

final scheduleControllerProvider =
    AsyncNotifierProvider<ScheduleController, List<Schedule>>(
      ScheduleController.new,
      retry: (_, _) => null,
    );

/// Schedule id -> why today's reminder is skipped ("Lunch logged").
final skippedTodayProvider = Provider.autoDispose<Map<int, String>>((ref) {
  final list = ref.watch(scheduleControllerProvider).value ?? const [];
  final today = ref.watch(todayProvider).value;
  if (today == null) return const {};
  final now = ref.watch(clockProvider)();
  return {for (final s in list) s.id: ?skipReason(s, today, now)};
});
