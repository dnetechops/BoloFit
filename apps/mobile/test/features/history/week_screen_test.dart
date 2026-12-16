import 'dart:convert';

import 'package:bolofit/features/history/domain/week.dart';
import 'package:bolofit/features/history/presentation/week_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _dayJson() => {
  'date': '2026-12-14',
  'timezone': 'Asia/Kolkata',
  'totals': {
    'kcal_in': 1000,
    'kcal_incomplete': false,
    'water_ml': 750,
    'water_goal_ml': 2500,
    'exercise_min': 30,
    'sleep_hours': 7.5,
  },
  'nutrients': [nutrientJson('iron', 'Iron', 'mg', 0, counted: 0)],
  'meals': [
    {
      'id': 21,
      'meal_slot': 'lunch',
      'logged_at': '2026-12-14T13:00:00+05:30',
      'kcal_total': 1000,
      'kcal_incomplete': false,
      'items': [
        {'id': 1, 'name': 'biryani', 'qty': 1, 'unit': 'plate', 'kcal': 1000},
      ],
    },
  ],
  'exercises': [
    {
      'id': 31,
      'name': 'Walk',
      'logged_at': '2026-12-14T07:00:00+05:30',
      'duration_min': 30,
      'distance_km': null,
      'sets': null,
      'reps': null,
      'weight_kg': null,
      'source': 'healthkit',
    },
    {
      'id': 32,
      'name': 'walk',
      'logged_at': '2026-12-14T07:40:00+05:30',
      'duration_min': 30,
      'distance_km': null,
      'sets': null,
      'reps': null,
      'weight_kg': null,
      'source': 'voice',
      'matched_to': 31,
    },
  ],
  'water': [
    {'id': 51, 'ml': 750, 'logged_at': '2026-12-14T09:30:00+05:30'},
  ],
  'sleep': [
    {
      'id': 41,
      'hours': 7.5,
      'logged_at': '2026-12-14T07:00:00+05:30',
      'source': 'healthkit',
    },
    {
      'id': 42,
      'hours': 6,
      'logged_at': '2026-12-14T07:30:00+05:30',
      'source': 'manual',
    },
  ],
};

final _busyWeek = weekJson(
  days: {
    0: {
      'kcal_in': 1000,
      'meals': 2,
      'water_ml': 750,
      'exercise_min': 30,
      'sleep_hours': 7.5,
      'steps': 9000,
    },
    1: {'kcal_in': 300, 'meals': 1, 'kcal_incomplete': true},
  },
  averages: {
    'kcal_in': 650,
    'water_ml': 750,
    'steps': 9000,
    'sleep_hours': 7.5,
    'exercise_min': 30,
  },
);

Future<FakeApi> _openWeek(WidgetTester tester, {Object? week}) async {
  final api = FakeApi()
    ..on('GET /me', 200, {'data': userJson()})
    ..on('GET /weeks/today', 200, {'data': week ?? _busyWeek});
  await pumpApp(
    tester,
    api: api,
    storage: MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    ),
  );
  await tester.tap(find.text('Week'));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  group('week helpers', () {
    test('labels and paging', () {
      expect(weekdayShort('2026-12-14'), 'Mon');
      expect(dayTitle('2026-12-20'), 'Sun 20 Dec');
      expect(weekRange('2026-12-14', '2026-12-20'), '14–20 Dec');
      expect(weekRange('2026-12-28', '2027-01-03'), '28 Dec – 3 Jan');
      expect(shiftWeeks('2026-12-14', -1), '2026-12-07');
      expect(shiftWeeks('2026-12-28', 1), '2027-01-04');
    });

    test('day summary line', () {
      final w = Week.fromJson(_busyWeek);
      expect(
        daySummaryLine(w.days[0]),
        '1,000 kcal · 750 ml · 30 min · 7.5 h sleep · 9,000 steps',
      );
      expect(daySummaryLine(w.days[1]), '300+ kcal');
      expect(daySummaryLine(w.days[2]), 'Nothing logged');
      expect(w.maxKcal, 1000);
      expect(w.isEmpty, isFalse);
    });
  });

  testWidgets('shows this week: bars, averages, past days only', (
    tester,
  ) async {
    await _openWeek(tester);

    expect(find.text('This week'), findsOneWidget);
    expect(find.byKey(const Key('week-bar-2026-12-20')), findsOneWidget);
    expect(find.text('650 kcal'), findsOneWidget);
    expect(find.text('7.5 h sleep'), findsOneWidget);
    expect(find.byKey(const Key('week-day-2026-12-14')), findsOneWidget);
    expect(find.byKey(const Key('week-day-2026-12-15')), findsOneWidget);
    expect(find.byKey(const Key('week-day-2026-12-16')), findsNothing);
    final next = tester.widget<IconButton>(find.byKey(const Key('week-next')));
    expect(next.onPressed, isNull, reason: 'no paging into the future');
  });

  testWidgets('an empty week says so', (tester) async {
    await _openWeek(tester, week: weekJson());

    expect(find.byKey(const Key('week-empty')), findsOneWidget);
    expect(find.text('–'), findsNWidgets(5));
  });

  testWidgets('pages back a week and forward again', (tester) async {
    final api = await _openWeek(tester);
    api.on('GET /weeks/2026-12-07', 200, {
      'data': weekJson(start: '2026-12-07', isCurrent: false),
    });
    api.on('GET /weeks/2026-12-14', 200, {'data': _busyWeek});

    await tester.tap(find.byKey(const Key('week-prev')));
    await tester.pumpAndSettle();
    expect(find.text('7–13 Dec'), findsOneWidget);
    expect(find.byKey(const Key('week-day-2026-12-13')), findsOneWidget);

    await tester.tap(find.byKey(const Key('week-next')));
    await tester.pumpAndSettle();
    expect(api.calls('GET /weeks/2026-12-14'), hasLength(1));
    expect(find.text('This week'), findsOneWidget);
  });

  testWidgets('a day opens with every entry; synced ones are locked', (
    tester,
  ) async {
    final api = await _openWeek(tester);
    api.on('GET /days/2026-12-14', 200, {'data': _dayJson()});

    await tester.scrollUntilVisible(
      find.byKey(const Key('week-day-2026-12-14')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('week-day-2026-12-14')));
    await tester.pumpAndSettle();

    expect(find.text('Mon 14 Dec'), findsOneWidget);
    expect(find.byKey(const Key('day-meal-21')), findsOneWidget);
    expect(find.text('1 plate biryani'), findsOneWidget);
    expect(find.byKey(const Key('day-water-51')), findsOneWidget);
    // Biryani has no USDA values: shown as unknown, never as zero.
    expect(find.byKey(const Key('day-nutrients')), findsOneWidget);
    expect(find.text('—'), findsOneWidget);

    // Said aloud and also synced: labelled, still editable, counted once by the API.
    expect(
      find.text('30 min · Also synced from your phone, counted once'),
      findsOneWidget,
    );
    // Synced workout: no editor.
    await tester.tap(find.byKey(const Key('day-exercise-31')));
    await tester.pumpAndSettle();
    expect(find.text('Edit exercise'), findsNothing);

    // Manual night can be edited even though the synced one counts.
    await tester.scrollUntilVisible(
      find.byKey(const Key('day-sleep-42')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<ListTile>(find.byKey(const Key('day-sleep-41'))).onTap,
      isNull,
    );
  });

  testWidgets('editing a meal from a day refreshes the day and the week', (
    tester,
  ) async {
    final api = await _openWeek(tester);
    api.on('GET /days/2026-12-14', 200, {'data': _dayJson()});
    api.on('PATCH /meals/21', 200, {'data': _dayJson()['meals'][0]});

    await tester.scrollUntilVisible(
      find.byKey(const Key('week-day-2026-12-14')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('week-day-2026-12-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('day-meal-21')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('food-qty-0')), '2');
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(api.calls('PATCH /meals/21'), hasLength(1));
    expect(api.calls('GET /days/2026-12-14'), hasLength(2));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(api.calls('GET /weeks/today').length, greaterThanOrEqualTo(2));
  });

  testWidgets('a failed load can be retried', (tester) async {
    final api = await _openWeek(tester, week: null);
    api.on('GET /weeks/today', 500, {'message': 'boom'});
    // Re-pull with the failing route.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load this week"), findsOneWidget);

    api.on('GET /weeks/today', 200, {'data': _busyWeek});
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('This week'), findsOneWidget);
  });
}
