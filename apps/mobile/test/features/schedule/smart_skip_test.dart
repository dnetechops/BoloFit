import 'dart:convert';

import 'package:bolofit/features/dashboard/domain/dashboard.dart';
import 'package:bolofit/features/schedule/domain/schedule.dart';
import 'package:bolofit/features/schedule/domain/smart_skip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import 'reminder_plan_test.dart' show sched;
import 'schedule_flow_test.dart' show scheduleJson;

Map<String, dynamic> lunchSlot() => {
  'slot': 'lunch',
  'kcal_total': 240,
  'kcal_incomplete': false,
  'meals': [
    {
      'id': 21,
      'meal_slot': 'lunch',
      'logged_at': '2026-12-15T12:40:00+05:30',
      'kcal_total': 240,
      'kcal_incomplete': false,
      'items': [
        {'id': 1, 'name': 'roti', 'qty': 2, 'unit': 'piece', 'kcal': 240},
      ],
    },
  ],
};

Map<String, dynamic> workout({String source = 'voice', num minutes = 30}) => {
  'id': 31,
  'name': 'Walking',
  'logged_at': '2026-12-15T06:30:00+05:30',
  'duration_min': minutes,
  'distance_km': null,
  'sets': null,
  'reps': null,
  'weight_kg': null,
  'source': source,
};

Dashboard day({
  List<Map<String, dynamic>> meals = const [],
  List<Map<String, dynamic>> exercises = const [],
  int waterMl = 0,
  List<Map<String, dynamic>> water = const [],
}) => Dashboard.fromJson(
  dashboardJson(
    mealsBySlot: meals,
    exercises: exercises,
    waterMl: waterMl,
    water: water,
  ),
);

// Tuesday 15 Dec 2026, 09:00 (the dashboard's date).
final morning = DateTime(2026, 12, 15, 9);

void main() {
  group('mealSlotFor', () {
    test('label wins, then the time decides', () {
      expect(
        mealSlotFor(sched(1, label: 'Nashta', time: '13:00')),
        'breakfast',
      );
      expect(
        mealSlotFor(sched(1, label: 'Evening chai', time: '08:00')),
        'snack',
      );
      expect(mealSlotFor(sched(1, label: 'Supper')), 'dinner');
      expect(mealSlotFor(sched(1, label: 'Eat', time: '08:00')), 'breakfast');
      expect(mealSlotFor(sched(1, label: 'Eat', time: '13:00')), 'lunch');
      expect(mealSlotFor(sched(1, label: 'Eat', time: '17:00')), 'snack');
      expect(mealSlotFor(sched(1, label: 'Eat', time: '20:00')), 'dinner');
    });
  });

  group('skipReason', () {
    test('meal: only the matching slot counts', () {
      final today = day(meals: [lunchSlot()]);
      expect(skipReason(sched(1), today, morning), 'Lunch logged');
      expect(
        skipReason(sched(2, label: 'Dinner', time: '20:00'), today, morning),
        isNull,
      );
    });

    test('workout: manual counts; a short synced walk does not', () {
      final gym = sched(1, type: 'gym', label: 'Gym', time: '18:00');
      expect(
        skipReason(gym, day(exercises: [workout()]), morning),
        'Workout logged',
      );
      expect(
        skipReason(
          gym,
          day(exercises: [workout(source: 'healthkit', minutes: 6)]),
          morning,
        ),
        isNull,
      );
      expect(
        skipReason(
          gym,
          day(exercises: [workout(source: 'health_connect', minutes: 25)]),
          morning,
        ),
        'Workout logged',
      );
    });

    test('water: goal reached, or a glass in the hour before', () {
      final w = sched(1, type: 'water', label: 'Water', time: '11:00');
      expect(skipReason(w, day(waterMl: 2500), morning), 'Water goal reached');
      Dashboard drank(String at) => day(
        waterMl: 250,
        water: [
          {'id': 1, 'ml': 250, 'logged_at': '2026-12-15T$at:00+05:30'},
        ],
      );
      expect(
        skipReason(w, drank('10:20'), morning),
        'Water logged in the last hour',
      );
      expect(skipReason(w, drank('09:30'), morning), isNull);
    });

    test('sleep, custom, inactive and other days never skip', () {
      final today = day(meals: [lunchSlot()], waterMl: 3000);
      expect(
        skipReason(sched(1, type: 'sleep', label: 'Bed'), today, morning),
        isNull,
      );
      expect(
        skipReason(sched(1, type: 'custom', label: 'Lunch'), today, morning),
        isNull,
      );
      expect(skipReason(sched(1, active: false), today, morning), isNull);
      expect(skipReason(sched(1), today, DateTime(2026, 12, 16, 9)), isNull);
      expect(skipReason(sched(1, days: ['mon']), today, morning), isNull);
    });

    test('doneToday collects the skippable ids', () {
      final list = <Schedule>[
        sched(1),
        sched(2, label: 'Dinner', time: '20:00'),
      ];
      expect(doneToday(list, day(meals: [lunchSlot()]), morning), {1});
      expect(doneToday(list, null, morning), isEmpty);
    });
  });

  testWidgets('a logged lunch drops today\'s lunch reminder and says why', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('GET /me', 200, {'data': userJson()})
      ..on('GET /schedules', 200, {
        'data': [
          scheduleJson(),
          scheduleJson(id: 2, label: 'Dinner', time: '20:00'),
        ],
      })
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(mealsBySlot: [lunchSlot()]),
      });
    final reminders = FakeReminderScheduler();
    await pumpApp(
      tester,
      api: api,
      storage: MemorySessionStorage(
        token: '1|abc',
        userJson: jsonEncode(userJson()),
      ),
      reminders: reminders,
      now: morning,
    );
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();

    // Repeating reminders (x0) start tomorrow; only dinner keeps a one-off
    // (x8) today, because lunch is already logged.
    expect([for (final r in reminders.scheduled) r.id], [10, 28, 20]);
    final once = reminders.scheduled[1];
    expect((once.once, once.startDay), (true, DateTime(2026, 12, 15)));
    expect(reminders.scheduled.first.startDay, DateTime(2026, 12, 16));

    expect(find.byKey(const Key('schedule-skipped-1')), findsOneWidget);
    expect(find.textContaining('Skipped today: Lunch logged'), findsOneWidget);
    expect(find.byKey(const Key('schedule-skipped-2')), findsNothing);
  });
}
