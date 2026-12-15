import 'package:bolofit/features/schedule/data/reminder_scheduler.dart';
import 'package:bolofit/features/schedule/domain/reminder_plan.dart';
import 'package:bolofit/features/schedule/domain/schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

Schedule sched(
  int id, {
  String type = 'meal',
  String label = 'Lunch',
  String? time = '13:00',
  List<String> days = weekdays,
  bool active = true,
}) => Schedule(
  id: id,
  type: type,
  label: label,
  time: time,
  days: days,
  active: active,
);

void main() {
  group('planReminders', () {
    test('every day collapses to one daily reminder', () {
      final plan = planReminders([sched(3)]);
      expect(plan.reminders, hasLength(1));
      final r = plan.reminders.single;
      expect((r.id, r.weekday, r.hour, r.minute), (30, null, 13, 0));
      expect(r.title, 'Lunch time');
    });

    test('specific days get one weekly reminder each, with stable ids', () {
      final plan = planReminders([
        sched(
          4,
          type: 'gym',
          label: 'Gym',
          time: '07:30',
          days: ['fri', 'mon', 'wed'],
        ),
      ]);
      expect(
        [for (final r in plan.reminders) (r.id, r.weekday)],
        [(41, 1), (43, 3), (45, 5)],
      );
      expect(plan.reminders.first.minute, 30);
    });

    test('inactive and time-less schedules are skipped', () {
      final plan = planReminders([
        sched(1, active: false),
        sched(2, time: null),
        sched(5, days: const []),
        sched(6, type: 'water', label: 'Water'),
      ]);
      expect([for (final r in plan.reminders) r.scheduleId], [6]);
      expect(plan.reminders.single.title, 'Time for some water');
    });

    test('drops whole schedules past the OS limit, never half of one', () {
      // 12 schedules x 6 days = 72 > 60: the first 10 fit (60), 2 are dropped.
      final plan = planReminders([
        for (var i = 1; i <= 12; i++)
          sched(i, days: const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat']),
      ]);
      expect(plan.reminders, hasLength(60));
      expect(plan.dropped, 12);
      expect(plan.reminders.map((r) => r.scheduleId).toSet(), {
        for (var i = 1; i <= 10; i++) i,
      });
    });
  });

  group('planReminders with today', () {
    // Tuesday 15 Dec 2026, 09:00.
    final now = DateTime(2026, 12, 15, 9);

    test('repeats start tomorrow; today gets a one-off if still ahead', () {
      final plan = planReminders([
        sched(1),
        sched(2, label: 'Breakfast', time: '08:00'),
      ], now: now);
      expect(
        [for (final r in plan.reminders) (r.id, r.once, r.startDay?.day)],
        [(18, true, 15), (10, false, 16), (20, false, 16)],
      );
      expect(plan.reminders.first.weekday, DateTime.tuesday);
    });

    test('done today: no one-off, tomorrow untouched', () {
      final plan = planReminders([sched(1)], now: now, doneToday: {1});
      expect([for (final r in plan.reminders) r.id], [10]);
    });

    test('not on today\'s days: no one-off', () {
      final plan = planReminders([
        sched(1, days: ['mon']),
      ], now: now);
      expect([for (final r in plan.reminders) r.id], [11]);
    });

    test('one-offs count toward the OS limit', () {
      // 10 schedules x 6 days = 60, plus a one-off each: only 8 fit (56).
      final plan = planReminders([
        for (var i = 1; i <= 10; i++)
          sched(i, days: const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat']),
      ], now: now);
      expect(plan.reminders.length, lessThanOrEqualTo(60));
      expect(plan.dropped, greaterThan(0));
    });
  });

  test('describeDays', () {
    expect(describeDays(weekdays), 'Every day');
    expect(describeDays(workdays), 'Weekdays');
    expect(describeDays(['sun', 'sat']), 'Weekends');
    expect(describeDays(['fri', 'mon', 'wed']), 'Mon Wed Fri');
  });

  test('sortSchedules matches the API order', () {
    final sorted = sortSchedules([
      sched(1, time: '09:00', active: false),
      sched(2, time: null),
      sched(3, time: '21:00'),
      sched(4, time: '07:00'),
    ]);
    expect([for (final s in sorted) s.id], [4, 3, 2, 1]);
  });

  test('ScheduleInput sends days in week order and a trimmed label', () {
    final json = const ScheduleInput(
      type: 'gym',
      label: '  Leg day ',
      time: '06:45',
      days: ['sun', 'mon'],
    ).toJson();
    expect(json, {
      'type': 'gym',
      'label': 'Leg day',
      'time': '06:45',
      'days': ['mon', 'sun'],
    });
  });

  group('nextInstance', () {
    setUpAll(tzdata.initializeTimeZones);

    PlannedReminder at(int h, int m, {int? weekday}) => PlannedReminder(
      id: 1,
      scheduleId: 1,
      weekday: weekday,
      hour: h,
      minute: m,
      title: 't',
      body: 'b',
    );

    test('later today, else tomorrow', () {
      final kolkata = tz.getLocation('Asia/Kolkata');
      // Tuesday 15 Dec 2026, 12:00 IST.
      final now = tz.TZDateTime(kolkata, 2026, 12, 15, 12);
      expect(
        nextInstance(at(13, 0), now),
        tz.TZDateTime(kolkata, 2026, 12, 15, 13),
      );
      expect(
        nextInstance(at(8, 0), now),
        tz.TZDateTime(kolkata, 2026, 12, 16, 8),
      );
    });

    test('weekly: next matching weekday, a week out if today has passed', () {
      final kolkata = tz.getLocation('Asia/Kolkata');
      final now = tz.TZDateTime(kolkata, 2026, 12, 15, 12); // Tuesday
      expect(
        nextInstance(at(7, 0, weekday: DateTime.friday), now),
        tz.TZDateTime(kolkata, 2026, 12, 18, 7),
      );
      expect(
        nextInstance(at(7, 0, weekday: DateTime.tuesday), now),
        tz.TZDateTime(kolkata, 2026, 12, 22, 7),
      );
    });

    test('never before startDay', () {
      final kolkata = tz.getLocation('Asia/Kolkata');
      final now = tz.TZDateTime(kolkata, 2026, 12, 15, 9);
      final r = PlannedReminder(
        id: 1,
        scheduleId: 1,
        weekday: null,
        hour: 13,
        minute: 0,
        title: 't',
        body: 'b',
        startDay: DateTime(2026, 12, 16),
      );
      expect(nextInstance(r, now), tz.TZDateTime(kolkata, 2026, 12, 16, 13));
    });

    test('keeps wall-clock time across a DST change', () {
      final ny = tz.getLocation('America/New_York');
      // Sat 7 Mar 2026 20:00; clocks spring forward on Sun 8 Mar.
      final now = tz.TZDateTime(ny, 2026, 3, 7, 20);
      final next = nextInstance(at(7, 0), now);
      expect((next.day, next.hour, next.minute), (8, 7, 0));
    });
  });
}
