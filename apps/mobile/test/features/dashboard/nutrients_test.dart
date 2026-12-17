import 'dart:convert';

import 'package:bolofit/features/dashboard/domain/nutrients.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Future<void> _open(WidgetTester tester, FakeApi api) => pumpApp(
  tester,
  api: api..on('GET /me', 200, {'data': userJson()}),
  storage: MemorySessionStorage(
    token: '1|abc',
    userJson: jsonEncode(userJson()),
  ),
);

final _lunch = {
  'slot': 'lunch',
  'kcal_total': 627,
  'kcal_incomplete': false,
  'meals': [
    {
      'id': 7,
      'meal_slot': 'lunch',
      'logged_at': '2026-12-15T13:00:00+05:30',
      'kcal_total': 627,
      'kcal_incomplete': false,
      'items': [
        {'id': 1, 'name': 'salmon', 'qty': 1, 'unit': 'piece', 'kcal': 177},
        {'id': 2, 'name': 'biryani', 'qty': 1, 'unit': 'plate', 'kcal': 450},
      ],
    },
  ],
};

void main() {
  test('labels: decimals by size, + when partial, dash when unknown', () {
    expect(nutrientLabel(11.135, 'µg'), '11.1 µg');
    expect(nutrientLabel(0.04, 'µg'), '0.04 µg');
    expect(nutrientLabel(0.5, 'mg'), '0.5 mg');
    expect(nutrientLabel(412.6, 'mg'), '413 mg');
    expect(nutrientLabel(2, 'mg', partial: true), '2+ mg');
    expect(nutrientLabel(1288.05, 'mg'), '1,288 mg');
    expect(nutrientLabel(0, 'mg'), '0 mg');
    expect(nutrientLabel(null, 'mg'), '—');
    expect(
      NutrientTotal.fromJson(
        nutrientJson('vitamin_b12', 'Vitamin B12', 'µg', 0, counted: 0),
      ).label,
      '—',
      reason: 'no food had a value: unknown, not zero',
    );
  });

  testWidgets('Today lists vitamins and minerals with a + for gaps', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(
          kcalIn: 627,
          mealsBySlot: [_lunch],
          nutrients: [
            nutrientJson('vitamin_d', 'Vitamin D', 'µg', 11.14, total: 2),
            nutrientJson('iron', 'Iron', 'mg', 0.29, total: 2),
            nutrientJson('calcium', 'Calcium', 'mg', 0, counted: 0, total: 2),
          ],
        ),
      });
    await _open(tester, api);

    await tester.scrollUntilVisible(
      find.byKey(const Key('today-nutrients')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Vitamins & minerals today'), findsOneWidget);
    expect(find.text('11.1+ µg'), findsOneWidget);
    expect(find.text('0.29+ mg'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
    expect(
      tester.widget<Text>(find.byKey(const Key('nutrients-note'))).data,
      contains('not a target or advice'),
    );
  });

  testWidgets('Today shows no card before any meal', (tester) async {
    final api = FakeApi()
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(
          nutrients: [
            nutrientJson('iron', 'Iron', 'mg', 0, counted: 0, total: 0),
          ],
        ),
      });
    await _open(tester, api);

    expect(find.byKey(const Key('today-nutrients')), findsNothing);
  });

  testWidgets('Week shows the daily average', (tester) async {
    final api = FakeApi()
      ..on('GET /weeks/today', 200, {
        'data': weekJson(
          days: {
            0: {'kcal_in': 177, 'meals': 1},
          },
          nutrientAverages: [
            {
              'key': 'vitamin_d',
              'name': 'Vitamin D',
              'unit': 'µg',
              'amount': 5.57,
              'incomplete': true,
            },
            {
              'key': 'folate',
              'name': 'Folate',
              'unit': 'µg DFE',
              'amount': 120.4,
              'incomplete': false,
            },
          ],
        ),
      });
    await _open(tester, api);
    await openWeek(tester);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('week-nutrients')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Vitamins & minerals, daily average'), findsOneWidget);
    expect(find.text('5.6+ µg'), findsOneWidget);
    expect(find.text('120 µg DFE'), findsOneWidget);
  });

  testWidgets('an empty week has no nutrients card', (tester) async {
    final api = FakeApi()..on('GET /weeks/today', 200, {'data': weekJson()});
    await _open(tester, api);
    await openWeek(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('week-nutrients')), findsNothing);
    expect(find.byKey(const Key('week-macros')), findsNothing);
  });

  testWidgets('Week shows protein, carbs and fat per day (M32)', (
    tester,
  ) async {
    Map<String, dynamic> avg(String key, String name, num v) => {
      'key': key,
      'name': name,
      'unit': 'g',
      'amount': v,
      'incomplete': key == 'fat',
    };
    final api = FakeApi()
      ..on('GET /weeks/today', 200, {
        'data': weekJson(
          days: {
            0: {'kcal_in': 568, 'meals': 1},
          },
          macroAverages: [
            avg('protein', 'Protein', 42.5),
            avg('carbs', 'Carbs', 180.2),
            avg('fat', 'Fat', 31),
          ],
        ),
      });
    await _open(tester, api);
    await openWeek(tester);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('week-macros')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Protein, carbs & fat, daily average'), findsOneWidget);
    expect(find.text('42.5 g'), findsOneWidget);
    expect(find.text('180 g'), findsOneWidget);
    expect(find.text('31+ g'), findsOneWidget);
    expect(find.textContaining('Amounts only, not a target'), findsWidgets);
  });
}
