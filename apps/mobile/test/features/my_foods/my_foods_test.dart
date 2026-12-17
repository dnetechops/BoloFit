import 'dart:convert';

import 'package:bolofit/features/my_foods/domain/own_food.dart';
import 'package:bolofit/features/voice_log/domain/voice_log_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../voice_log/fixtures.dart';

Map<String, dynamic> _own({
  int id = 3,
  String name = 'thepla',
  String? unit,
  num kcal = 120,
}) => {
  'id': id,
  'name': name,
  'unit': unit,
  'kcal': kcal,
  'per_100': unit == 'g' || unit == 'ml',
};

Map<String, dynamic> _meal() => {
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
      'kcal_source': 'db',
    },
    {
      'id': 2,
      'name': 'thepla',
      'qty': 2,
      'unit': null,
      'kcal': null,
      'kcal_source': 'unmatched',
    },
  ],
};

void main() {
  late FakeApi api;
  late MemorySessionStorage storage;

  setUp(() {
    api = FakeApi()..on('GET /me', 200, {'data': userJson()});
    storage = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
  });

  group('domain', () {
    test('labels say what the number is for', () {
      expect(amountLabel(null), 'per serving');
      expect(amountLabel(' Bowl '), 'per bowl');
      expect(amountLabel('g'), 'per 100 g');
      expect(kcalFieldLabel(''), 'Calories in one serving');
      expect(kcalFieldLabel('piece'), 'Calories in one piece');
      expect(kcalFieldLabel('ml'), 'Calories in 100 ml');
      expect(kcalFieldLabel('Katoris'), 'Calories in one katori');
      expect(amountLabel('pcs'), 'per piece');
      expect(
        OwnFood.fromJson(_own(unit: 'g', kcal: 350)).line,
        '350 kcal per 100 g',
      );
    });

    test('the card shows the number for the unit the user typed', () {
      final f = OwnFood.fromJson(_own(unit: 'g', kcal: 350));
      expect(OwnFoodSaved(f, 0, entered: 350).kcalPerQty('g'), 3.5);
      expect(OwnFoodSaved(f, 0, entered: 3500).kcalPerQty('kg'), 3500);
      expect(OwnFoodSaved(f, 0, entered: 150).kcalPerQty('katoris'), 150);
      expect(OwnFoodSaved(f, 0).kcalPerQty('g'), isNull);
    });

    test('validation and the saved message', () {
      expect(validateOwnKcal(''), 'Enter the calories');
      expect(validateOwnKcal('-1'), "Calories can't be negative");
      expect(validateOwnKcal('5001'), 'Enter up to 5000 kcal');
      expect(validateOwnKcal('0'), isNull);
      final f = OwnFood.fromJson(_own());
      expect(ownFoodSavedMessage(OwnFoodSaved(f, 0)), 'Saved thepla.');
      expect(
        ownFoodSavedMessage(OwnFoodSaved(f, 1)),
        'Saved thepla. 1 saved meal updated.',
      );
      expect(
        ownFoodSavedMessage(OwnFoodSaved(f, 3)),
        'Saved thepla. 3 saved meals updated.',
      );
    });

    test('a draft item with the user\'s own number', () {
      final i = FoodItemDraft.fromJson({
        'name': 'thepla',
        'qty': 2,
        'unit': null,
        'kcal': 240,
        'kcal_source': 'own',
      });
      expect(i.status, KcalStatus.own);
      expect(i.kcal, 240);
      expect(i.withQty(3).kcal, 360);
    });
  });

  testWidgets('Log card: add calories for an unknown food, then save', (
    tester,
  ) async {
    api
      ..on(
        'POST /voice-logs',
        200,
        voiceLogJson(
          transcript: '2 thepla and a plate of thepla',
          entries: [
            entryJson({
              'meal_slot': 'lunch',
              'food_items': [
                item('thepla', 2, null),
                item('thepla', 1, 'plate'),
                item('roti', 1, 'piece', kcal: 120, foodId: 4),
              ],
            }),
          ],
        ),
      )
      ..on('POST /my-foods', 201, {
        'data': _own(),
        'meta': {'meals_updated': 0},
      })
      ..on('POST /voice-logs/7/confirm', 201, confirmedJson());
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('log-text')), 'thepla');
    await tester.pump();
    await tester.tap(find.byKey(const Key('log-send')));
    await tester.pumpAndSettle();

    expect(find.text('Add calories'), findsNWidgets(2));
    expect(find.byKey(const Key('item-add-kcal-0-2')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('item-add-kcal-0-0')));
    await tester.tap(find.byKey(const Key('item-add-kcal-0-0')));
    await tester.pumpAndSettle();
    expect(find.text('Add calories for thepla'), findsOneWidget);
    expect(find.text('Calories in one serving'), findsOneWidget);

    // Checked on the phone first.
    await tester.enterText(find.byKey(const Key('own-food-kcal')), '6000');
    await tester.tap(find.byKey(const Key('own-food-save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter up to 5000 kcal'), findsOneWidget);
    expect(api.calls('POST /my-foods'), isEmpty);

    await tester.enterText(find.byKey(const Key('own-food-kcal')), '120');
    await tester.tap(find.byKey(const Key('own-food-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('POST /my-foods'), {
      'name': 'thepla',
      'unit': null,
      'kcal': 120.0,
    });
    expect(find.text('Add calories for thepla'), findsNothing);
    expect(find.text('240 kcal · your number'), findsOneWidget);
    // The plate is another unit: still unknown.
    expect(find.text('Not in food list · calories unknown'), findsOneWidget);
    expect(find.text('Add calories'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('log-confirm')));
    await tester.tap(find.byKey(const Key('log-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls('POST /voice-logs/7/confirm'), hasLength(1));
  });

  testWidgets('Log card: a plural unit still shows the typed number', (
    tester,
  ) async {
    api
      ..on(
        'POST /voice-logs',
        200,
        voiceLogJson(
          entries: [
            entryJson({
              'meal_slot': 'lunch',
              'food_items': [item('thepla', 2, 'katoris')],
            }),
          ],
        ),
      )
      // The server stores it as "katori".
      ..on('POST /my-foods', 201, {
        'data': _own(unit: 'katori', kcal: 150),
        'meta': {'meals_updated': 0},
      });
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('log-text')), 'thepla');
    await tester.pump();
    await tester.tap(find.byKey(const Key('log-send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('item-add-kcal-0-0')));
    await tester.pumpAndSettle();
    expect(find.text('Calories in one katori'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('own-food-kcal')), '150');
    await tester.tap(find.byKey(const Key('own-food-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('POST /my-foods')['unit'], 'katoris');
    expect(find.text('300 kcal · your number'), findsOneWidget);
  });

  testWidgets('a server error shows on the field', (tester) async {
    api
      ..on(
        'POST /voice-logs',
        200,
        voiceLogJson(
          entries: [
            entryJson({
              'meal_slot': 'lunch',
              'food_items': [item('thepla', 2, null)],
            }),
          ],
        ),
      )
      ..on('POST /my-foods', 422, {
        'message': 'Invalid',
        'errors': {
          'kcal': ['Enter up to 5000 kcal.'],
        },
      });
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('log-text')), 'thepla');
    await tester.pump();
    await tester.tap(find.byKey(const Key('log-send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('item-add-kcal-0-0')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('own-food-kcal')), '100');
    await tester.tap(find.byKey(const Key('own-food-save')));
    await tester.pumpAndSettle();

    expect(find.text('Enter up to 5000 kcal.'), findsOneWidget);
    expect(find.text('Not in food list · calories unknown'), findsOneWidget);
  });

  testWidgets('saved meal: add calories, the day reloads', (tester) async {
    api
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(
          mealsBySlot: [
            {
              'slot': 'lunch',
              'kcal_total': 240,
              'kcal_incomplete': true,
              'meals': [_meal()],
            },
          ],
        ),
      })
      ..on('POST /my-foods', 201, {
        'data': _own(),
        'meta': {'meals_updated': 1},
      });
    await pumpApp(tester, api: api, storage: storage);
    await tester.scrollUntilVisible(
      find.byKey(const Key('today-meal-21')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('today-meal-21')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('meal-add-kcal-roti')), findsNothing);
    await tester.tap(find.byKey(const Key('meal-add-kcal-thepla')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('own-food-kcal')), '120');
    await tester.tap(find.byKey(const Key('own-food-save')));
    await tester.pumpAndSettle();

    expect(find.text('Edit meal'), findsNothing);
    expect(find.text('Saved thepla. 1 saved meal updated.'), findsOneWidget);
    expect(api.calls('GET /dashboard/today').length, 2, reason: 'refreshed');
  });

  testWidgets('Profile → My foods: list, add, delete', (tester) async {
    api
      ..on('GET /my-foods', 200, {
        'data': [_own(), _own(id: 4, name: 'makhana', unit: 'g', kcal: 350)],
      })
      ..on('POST /my-foods', 201, {
        'data': _own(id: 5, name: 'khakhra', unit: 'piece', kcal: 90),
        'meta': {'meals_updated': 0},
      })
      ..on('DELETE /my-foods/3', 204);
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-my-foods')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('profile-my-foods')));
    await tester.pumpAndSettle();

    expect(find.text('thepla'), findsOneWidget);
    expect(find.text('120 kcal per serving'), findsOneWidget);
    expect(find.text('350 kcal per 100 g'), findsOneWidget);

    // Add one by hand: the field label follows the unit.
    await tester.tap(find.byKey(const Key('own-food-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('own-food-name')), 'Khakhra');
    await tester.enterText(find.byKey(const Key('own-food-unit')), 'g');
    await tester.pump();
    expect(find.text('Calories in 100 g'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('own-food-unit')), 'piece');
    await tester.enterText(find.byKey(const Key('own-food-kcal')), '90');
    await tester.tap(find.byKey(const Key('own-food-save')));
    await tester.pumpAndSettle();
    expect(api.lastBody('POST /my-foods'), {
      'name': 'Khakhra',
      'unit': 'piece',
      'kcal': 90.0,
    });
    expect(find.text('Saved khakhra.'), findsOneWidget);
    expect(api.calls('GET /my-foods').length, 2, reason: 'reloaded');

    await tester.tap(find.byKey(const Key('own-food-delete-3')));
    await tester.pumpAndSettle();
    expect(find.text('Delete thepla?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('own-food-delete-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls('DELETE /my-foods/3'), hasLength(1));
    expect(api.calls('GET /my-foods').length, 3);
  });

  testWidgets('My foods: empty state', (tester) async {
    api.on('GET /my-foods', 200, {'data': <Object>[]});
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-my-foods')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('profile-my-foods')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('own-foods-empty')), findsOneWidget);
  });
}
