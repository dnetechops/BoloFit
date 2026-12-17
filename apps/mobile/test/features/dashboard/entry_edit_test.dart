import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _meal() => {
  'id': 21,
  'meal_slot': 'lunch',
  'logged_at': '2026-12-15T13:00:00+05:30',
  'kcal_total': 240,
  'kcal_incomplete': false,
  'items': [
    {'id': 1, 'name': 'roti', 'qty': 2, 'unit': 'piece', 'kcal': 240},
  ],
};

Map<String, dynamic> _exercise(String source) => {
  'id': 31,
  'name': 'Walk',
  'logged_at': '2026-12-15T07:00:00+05:30',
  'duration_min': 30,
  'distance_km': null,
  'sets': null,
  'reps': null,
  'weight_kg': null,
  'source': source,
};

Map<String, dynamic> _day({String exerciseSource = 'manual'}) => {
  ...dashboardJson(
    waterMl: 250,
    sleep: {
      'id': 41,
      'hours': 6,
      'started_at': null,
      'ended_at': '2026-12-15T06:00:00+05:30',
      'source': 'manual',
    },
    mealsBySlot: [
      {
        'slot': 'lunch',
        'kcal_total': 240,
        'kcal_incomplete': false,
        'meals': [_meal()],
      },
    ],
    exercises: [_exercise(exerciseSource)],
  ),
  'water': [
    {'id': 51, 'ml': 250, 'logged_at': '2026-12-15T09:30:00+05:30'},
  ],
};

Future<FakeApi> _boot(WidgetTester tester, {String source = 'manual'}) async {
  final api = FakeApi()
    ..on('GET /me', 200, {'data': userJson()})
    ..on('GET /dashboard/today', 200, {'data': _day(exerciseSource: source)});
  await pumpApp(
    tester,
    api: api,
    storage: MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    ),
  );
  return api;
}

Future<void> _scrollTo(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  // Built is not the same as on screen: bring it fully into view.
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('edit a meal: change slot and foods, then Today reloads', (
    tester,
  ) async {
    final api = await _boot(tester);
    api.on('PATCH /meals/21', 200, {'data': _meal()});

    await _scrollTo(tester, const Key('today-meal-21'));
    await tester.tap(find.byKey(const Key('today-meal-21')));
    await tester.pumpAndSettle();

    expect(find.text('Edit meal'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('food-qty-0')), '3');
    await tester.tap(find.byKey(const Key('food-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('food-name-1')), 'dal');
    await tester.tap(find.byKey(const Key('meal-slot')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dinner').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /meals/21'), {
      'meal_slot': 'dinner',
      'items': [
        {'name': 'roti', 'qty': 3.0, 'unit': 'piece'},
        {'name': 'dal', 'qty': null, 'unit': null},
      ],
    });
    expect(find.text('Edit meal'), findsNothing);
    expect(api.calls('GET /dashboard/today').length, 2, reason: 'refreshed');
  });

  testWidgets('an empty food name is caught before saving', (tester) async {
    final api = await _boot(tester);

    await _scrollTo(tester, const Key('today-meal-21'));
    await tester.tap(find.byKey(const Key('today-meal-21')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('food-name-0')), ' ');
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(find.text('Name the food'), findsOneWidget);
    expect(api.calls('PATCH /meals/21'), isEmpty);
  });

  testWidgets('delete a meal after confirming', (tester) async {
    final api = await _boot(tester);
    api.on('DELETE /meals/21', 204);

    await _scrollTo(tester, const Key('today-meal-21'));
    await tester.tap(find.byKey(const Key('today-meal-21')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete this meal?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('entry-delete-confirm')));
    await tester.pumpAndSettle();

    expect(api.calls('DELETE /meals/21'), hasLength(1));
    expect(find.text('Edit meal'), findsNothing);
  });

  testWidgets('edit an exercise; server 422 shows on the field', (
    tester,
  ) async {
    final api = await _boot(tester);
    api.on('PATCH /exercises/31', 422, {
      'message': 'Invalid',
      'errors': {
        'duration_min': ['Too long.'],
      },
    });

    await _scrollTo(tester, const Key('today-exercise-31'));
    await tester.tap(find.byKey(const Key('today-exercise-31')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('exercise-minutes')), '45');
    await tester.enterText(find.byKey(const Key('exercise-km')), '3.5');
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /exercises/31'), {
      'name': 'Walk',
      'duration_min': 45.0,
      'distance_km': 3.5,
    });
    expect(find.text('Too long.'), findsOneWidget);
    expect(find.text('Edit exercise'), findsOneWidget, reason: 'stays open');
  });

  testWidgets('a synced workout is read-only', (tester) async {
    await _boot(tester, source: 'healthkit');

    await _scrollTo(tester, const Key('today-exercise-31'));
    await tester.tap(find.byKey(const Key('today-exercise-31')));
    await tester.pumpAndSettle();

    expect(find.text('Edit exercise'), findsNothing);
    expect(
      find.text('Synced from your health app. Edit it there.'),
      findsOneWidget,
    );
  });

  testWidgets('change a glass of water from the water tile', (tester) async {
    final api = await _boot(tester);
    api.on('PATCH /water/51', 200, {
      'data': {'id': 51, 'ml': 500, 'logged_at': '2026-12-15T09:30:00+05:30'},
    });

    await tester.tap(find.byKey(const Key('today-water')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('water-51')));
    await tester.pumpAndSettle();
    expect(find.text('Water at 09:30'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '500');
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /water/51'), {'ml': 500});
    expect(find.text('Water at 09:30'), findsNothing);
  });

  testWidgets('change last night\'s sleep from the sleep tile', (tester) async {
    final api = await _boot(tester);
    api.on('PATCH /sleep/41', 200, {
      'data': {
        'id': 41,
        'hours': 7.5,
        'logged_at': '2026-12-15T06:00:00+05:30',
        'source': 'manual',
      },
    });

    await tester.tap(find.byKey(const Key('today-sleep')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '7.5');
    await tester.tap(find.byKey(const Key('entry-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /sleep/41'), {'hours': 7.5});
  });
}
