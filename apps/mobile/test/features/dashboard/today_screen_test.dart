import 'dart:convert';

import 'package:bolofit/features/dashboard/domain/dashboard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('Today shows synced steps and sleep next to voice-logged food', (
    tester,
  ) async {
    final dinnerAt = DateTime.now().add(const Duration(days: 3));
    final api = FakeApi()
      ..on('GET /me', 200, {'data': userJson()})
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(
          steps: 5400,
          activeKcal: 210,
          kcalIn: 540,
          kcalIncomplete: true,
          waterMl: 500,
          sleep: {
            'hours': 6.75,
            'started_at': '2026-12-14T23:15:00+05:30',
            'ended_at': '2026-12-15T06:45:00+05:30',
            'source': 'healthkit',
          },
          mealsBySlot: [
            {
              'slot': 'lunch',
              'kcal_total': 240,
              'kcal_incomplete': true,
              'meals': [
                {
                  'id': 21,
                  'meal_slot': 'lunch',
                  'logged_at': '2026-12-15T13:00:00+05:30',
                  'kcal_total': 240,
                  'kcal_incomplete': true,
                  'items': [
                    {
                      'id': 1,
                      'name': 'roti',
                      'qty': 2,
                      'unit': 'piece',
                      'kcal': 240,
                    },
                    {
                      'id': 2,
                      'name': 'mystery curry',
                      'qty': null,
                      'unit': null,
                      'kcal': null,
                    },
                  ],
                },
              ],
            },
          ],
          exercises: [
            {
              'id': 31,
              'name': 'Running',
              'logged_at': '2026-12-15T06:30:00+05:30',
              'duration_min': 35.5,
              'distance_km': 5.2,
              'sets': null,
              'reps': null,
              'weight_kg': null,
              'source': 'healthkit',
            },
          ],
          nextReminder: {
            'schedule_id': 4,
            'type': 'meal',
            'label': 'Dinner',
            'at':
                '${dinnerAt.toIso8601String().substring(0, 10)}T20:30:00+05:30',
          },
        ),
      });
    await pumpApp(
      tester,
      api: api,
      storage: MemorySessionStorage(
        token: '1|abc',
        userJson: jsonEncode(userJson()),
      ),
    );

    expect(find.text('5,400'), findsOneWidget);
    expect(find.text('of 8,000 steps'), findsOneWidget);
    expect(find.text('540+'), findsOneWidget);
    expect(find.text('kcal eaten · 210 burned'), findsOneWidget);
    expect(find.text('of 2500 ml water'), findsOneWidget);
    expect(find.text('6h 45m'), findsOneWidget);
    expect(find.text('23:15–06:45'), findsOneWidget);
    expect(find.text('Next: Dinner'), findsOneWidget);
    expect(
      find.text(
        whenLabel(
          DateTime.now(),
          DateTime(dinnerAt.year, dinnerAt.month, dinnerAt.day, 20, 30),
        ),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('today-empty')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const Key('today-exercise-31')),
      200,
    );
    expect(find.text('2 piece roti, mystery curry'), findsOneWidget);
    expect(find.text('240+ kcal'), findsOneWidget);
    expect(find.text('35.5 min · 5.2 km'), findsOneWidget);
    expect(find.byIcon(Icons.watch), findsOneWidget, reason: 'synced workout');
  });

  testWidgets('no data yet: dashes, not zeros, and a nudge to the mic', (
    tester,
  ) async {
    final api = FakeApi()..on('GET /me', 200, {'data': userJson()});
    await pumpApp(
      tester,
      api: api,
      storage: MemorySessionStorage(
        token: '1|abc',
        userJson: jsonEncode(userJson()),
      ),
    );

    expect(find.text('—'), findsNWidgets(2), reason: 'steps and sleep');
    expect(find.byKey(const Key('today-empty')), findsOneWidget);
    expect(find.byKey(const Key('today-next-reminder')), findsNothing);
  });

  testWidgets('Activity & heart card: raw values, HRV method named; hidden '
      'without a watch', (tester) async {
    final api = FakeApi()
      ..on('GET /me', 200, {'data': userJson()})
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(
          steps: 6400,
          heart: {
            'distance_km': 4.82,
            'floors': 1,
            'resting_hr': 58,
            'avg_hr': 74,
            'hrv_ms': 41.3,
            'hrv_method': 'sdnn',
          },
        ),
      });
    await pumpApp(
      tester,
      api: api,
      storage: MemorySessionStorage(
        token: '1|abc',
        userJson: jsonEncode(userJson()),
      ),
    );

    final card = find.byKey(const Key('today-heart'));
    expect(card, findsOneWidget);
    for (final t in [
      '4.8 km',
      '1 floor',
      '58 bpm resting',
      '74 bpm average',
      '41 ms HRV (SDNN)',
    ]) {
      expect(
        find.descendant(of: card, matching: find.text(t)),
        findsOneWidget,
        reason: t,
      );
    }
    expect(find.textContaining('not medical advice'), findsOneWidget);
  });

  testWidgets('no heart or distance data: no card', (tester) async {
    final api = FakeApi()
      ..on('GET /me', 200, {'data': userJson()})
      ..on('GET /dashboard/today', 200, {'data': dashboardJson(steps: 100)});
    await pumpApp(
      tester,
      api: api,
      storage: MemorySessionStorage(
        token: '1|abc',
        userJson: jsonEncode(userJson()),
      ),
    );
    expect(find.byKey(const Key('today-heart')), findsNothing);
  });
}
