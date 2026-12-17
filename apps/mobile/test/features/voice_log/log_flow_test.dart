import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import 'fixtures.dart';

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

  Future<void> openLog(WidgetTester tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('log-text')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('log-send')));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('log-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('log-confirm')));
    await tester.pumpAndSettle();
  }

  testWidgets('mic is ready; send waits for text', (tester) async {
    await openLog(tester);

    final mic = tester.widget<IconButton>(find.byKey(const Key('log-mic')));
    expect(mic.onPressed, isNotNull);
    final sendBtn = tester.widget<IconButton>(
      find.byKey(const Key('log-send')),
    );
    expect(sendBtn.onPressed, isNull, reason: 'nothing typed yet');
  });

  testWidgets(
    'a usual-meal chip makes a card without typing; saving reloads the chips',
    (tester) async {
      api.on('GET /meals/frequent', 200, {
        'data': [
          {
            'key': 'abc123def456',
            'meal_slot': 'lunch',
            'label': '2 roti, dal, curd',
            'times': 3,
            'last_logged_at': '2026-12-15T07:30:00+00:00',
            'items': [
              {'name': 'roti', 'qty': 2, 'unit': 'piece'},
              {'name': 'dal', 'qty': null, 'unit': null},
              {'name': 'curd', 'qty': null, 'unit': null},
            ],
          },
        ],
      });
      api.on(
        'POST /meals/frequent/abc123def456/draft',
        200,
        voiceLogJson(
          transcript: '2 roti, dal, curd',
          entries: [lunchAndWalk().first],
        ),
      );
      api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
      await openLog(tester);

      expect(find.text('Your usual meals'), findsOneWidget);
      await tester.tap(find.byKey(const Key('usual-abc123def456')));
      await tester.pumpAndSettle();

      expect(api.calls('POST /voice-logs'), isEmpty, reason: 'no Groq parse');
      expect(api.lastBody('POST /meals/frequent/abc123def456/draft'), {
        'timezone': 'Asia/Kolkata',
      });
      expect(find.text('roti'), findsOneWidget);
      expect(find.byKey(const Key('usual-meals')), findsNothing);

      await save(tester);
      expect(api.calls('POST /voice-logs/7/confirm'), hasLength(1));
      expect(api.calls('GET /meals/frequent'), hasLength(2));
    },
  );

  testWidgets('no usual meals yet, or an error: no chip row', (tester) async {
    await openLog(tester); // GET /meals/frequent is unrouted here (an error)
    expect(find.byKey(const Key('usual-meals')), findsNothing);
    expect(find.text('Your usual meals'), findsNothing);

    api.on('GET /meals/frequent', 200, {'data': <Object>[]});
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('usual-meals')), findsNothing);
  });

  testWidgets('type -> card -> edit -> save -> Today shows it', (tester) async {
    api.on('POST /voice-logs', 200, voiceLogJson());
    api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
    await openLog(tester);

    await send(
      tester,
      '2 roti, dal and curd for lunch, then walked 30 minutes',
    );

    // Request: the text plus the device timezone.
    expect(api.lastBody('POST /voice-logs'), {
      'text': '2 roti, dal and curd for lunch, then walked 30 minutes',
      'timezone': 'Asia/Kolkata',
    });

    // The card.
    expect(find.byKey(const Key('log-transcript')), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('roti'), findsOneWidget);
    expect(find.text('240 kcal · estimated'), findsOneWidget);
    expect(find.text('≈ 490 kcal'), findsOneWidget);
    expect(find.text('walking'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);

    // Edit: 3 roti (kcal follows), drop curd.
    await tester.enterText(find.byKey(const Key('item-qty-0-0')), '3');
    await tester.pump();
    expect(find.text('360 kcal · estimated'), findsOneWidget);
    expect(find.text('≈ 610 kcal'), findsOneWidget);
    await tester.tap(find.byKey(const Key('item-remove-0-2')));
    await tester.pumpAndSettle();
    expect(find.text('curd'), findsNothing);
    expect(find.text('≈ 510 kcal'), findsOneWidget);

    // After saving, Today reloads with the new meal.
    api.on('GET /dashboard/today', 200, {
      'data': dashboardJson(
        kcalIn: 510,
        mealsBySlot: [
          {
            'slot': 'lunch',
            'kcal_total': 510,
            'kcal_incomplete': false,
            'meals': [
              {
                'id': 11,
                'meal_slot': 'lunch',
                'logged_at': '2026-12-14T13:00:00+05:30',
                'kcal_total': 510,
                'kcal_incomplete': false,
                'items': [
                  {
                    'id': 1,
                    'name': 'roti',
                    'qty': 3,
                    'unit': 'piece',
                    'kcal': 360,
                  },
                  {
                    'id': 2,
                    'name': 'dal',
                    'qty': null,
                    'unit': null,
                    'kcal': 150,
                  },
                ],
              },
            ],
          },
        ],
        exercises: [
          {
            'id': 12,
            'name': 'walking',
            'logged_at': '2026-12-14T13:45:00+05:30',
            'duration_min': 30,
            'distance_km': null,
            'sets': null,
            'reps': null,
            'weight_kg': null,
            'source': 'voice',
          },
        ],
      ),
    });
    await save(tester);

    final draft = api.lastBody('POST /voice-logs/7/confirm')['draft'] as Map;
    final meal = (draft['entries'] as List)[0] as Map;
    expect(meal['meal_slot'], 'lunch');
    expect(meal['food_items'], [
      {'name': 'roti', 'qty': 3.0, 'unit': 'piece'},
      {'name': 'dal', 'qty': null, 'unit': null},
    ]);
    expect(((draft['entries'] as List)[1] as Map)['duration_min'], 30.0);

    expect(find.text('Saved to Today'), findsOneWidget);
    expect(find.byKey(const Key('today-meal-11')), findsOneWidget);
    expect(find.text('3 piece roti, dal'), findsOneWidget);
    expect(find.text('510 kcal'), findsOneWidget);
    expect(find.text('walking'), findsOneWidget);
    expect(api.calls('GET /dashboard/today'), hasLength(2));

    // Back on Log: a fresh, empty composer.
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('log-confirm')), findsNothing);
    final field = tester.widget<TextField>(find.byKey(const Key('log-text')));
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('unknown food and follow-up questions are shown inline', (
    tester,
  ) async {
    api.on(
      'POST /voice-logs',
      200,
      voiceLogJson(
        transcript: 'quinoa bowl and a banana, did pushups',
        entries: [
          entryJson({
            'meal_slot': 'dinner',
            'food_items': [
              item('quinoa bowl', 1, 'bowl'),
              item('banana', 1, 'piece', kcal: 105),
            ],
          }),
          entryJson({'type': 'exercise', 'exercise_name': 'push-up'}),
        ],
        unclear: ['How many sets and reps of push-ups?'],
      ),
    );
    await openLog(tester);
    await send(tester, 'quinoa bowl and a banana, did pushups');

    expect(find.text('Not in food list · calories unknown'), findsOneWidget);
    expect(find.text('≈ 105 kcal +'), findsOneWidget);
    expect(find.text('How many sets and reps of push-ups?'), findsOneWidget);
  });

  testWidgets('"Did you mean ...?" renames an unknown food only when tapped', (
    tester,
  ) async {
    api.on(
      'POST /voice-logs',
      200,
      voiceLogJson(
        transcript: '2 plates biriyani and briyani',
        entries: [
          entryJson({
            'meal_slot': 'lunch',
            'food_items': [
              item(
                'biriyani',
                2,
                'plate',
                suggestion: {'name': 'biryani', 'kcal': 900},
              ),
              item(
                'biriyani',
                1,
                'plate',
                suggestion: {'name': 'biryani', 'kcal': 450},
              ),
            ],
          }),
        ],
      ),
    );
    api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
    await openLog(tester);
    await send(tester, '2 plates biriyani and briyani');

    expect(find.text('Did you mean biryani?'), findsNWidgets(2));
    expect(find.text('Not in food list · calories unknown'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('item-suggest-0-0')));
    await tester.pumpAndSettle();
    expect(find.text('Did you mean biryani?'), findsOneWidget);
    expect(find.text('900 kcal · estimated'), findsOneWidget);
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('item-name-0-0')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, 'biryani');

    // Typing a name instead drops the suggestion; the server checks it.
    await tester.enterText(find.byKey(const Key('item-name-0-1')), 'pulao');
    await tester.pump();
    expect(find.text('Did you mean biryani?'), findsNothing);
    await save(tester);

    final draft = api.lastBody('POST /voice-logs/7/confirm')['draft'] as Map;
    final items = ((draft['entries'] as List)[0] as Map)['food_items'] as List;
    expect(items, [
      {'name': 'biryani', 'qty': 2.0, 'unit': 'plate'},
      {'name': 'pulao', 'qty': 1.0, 'unit': 'plate'},
    ]);
  });

  testWidgets(
    'entries can be removed and items added; a blank item blocks saving',
    (tester) async {
      api.on('POST /voice-logs', 200, voiceLogJson());
      api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
      await openLog(tester);
      await send(
        tester,
        '2 roti, dal and curd for lunch, then walked 30 minutes',
      );

      await tester.tap(find.byKey(const Key('entry-delete-1')));
      await tester.pumpAndSettle();
      expect(find.text('walking'), findsNothing);

      await tester.tap(find.byKey(const Key('meal-add-item-0')));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text('Name the food'), findsOneWidget);
      expect(api.calls('POST /voice-logs/7/confirm'), isEmpty);

      await tester.enterText(find.byKey(const Key('item-name-0-3')), 'Egg');
      await tester.enterText(find.byKey(const Key('item-qty-0-3')), '2');
      await tester.pump();
      expect(find.text('Calories checked on save'), findsOneWidget);
      await save(tester);

      final draft = api.lastBody('POST /voice-logs/7/confirm')['draft'] as Map;
      expect(draft['entries'], hasLength(1));
      final items =
          ((draft['entries'] as List)[0] as Map)['food_items'] as List;
      expect(items.last, {'name': 'Egg', 'qty': 2.0, 'unit': null});
    },
  );

  testWidgets('schedule changes are listed and can be switched off', (
    tester,
  ) async {
    api.on(
      'POST /voice-logs',
      200,
      voiceLogJson(
        transcript: 'gym at 7am mon wed fri and remind me to drink water',
        entries: [],
        scheduleChanges: [
          {
            'action': 'update',
            'type': 'gym',
            'label': 'Gym',
            'time': '07:00',
            'days': ['mon', 'wed', 'fri'],
          },
          {
            'action': 'add',
            'type': 'water',
            'label': 'Water',
            'time': '10:00',
            'days': ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
          },
        ],
      ),
    );
    api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
    await openLog(tester);
    await send(tester, 'gym at 7am mon wed fri and remind me to drink water');

    expect(
      find.text('Change Gym reminder: 07:00, Mon Wed Fri'),
      findsOneWidget,
    );
    expect(find.text('Add Water reminder: 10:00, every day'), findsOneWidget);

    await tester.tap(find.byKey(const Key('schedule-toggle-1')));
    await tester.pumpAndSettle();
    await save(tester);

    final changes =
        (api.lastBody('POST /voice-logs/7/confirm')['draft']
                as Map)['schedule_changes']
            as List;
    expect(changes, hasLength(1));
    expect((changes.single as Map)['label'], 'Gym');
  });

  testWidgets('a parse failure keeps the text so it can be edited and resent', (
    tester,
  ) async {
    api.on('POST /voice-logs', 422, {
      'message': 'Could not understand that. Please edit and retry.',
      'id': 7,
      'transcript': 'asdf',
    });
    await openLog(tester);
    await send(tester, 'asdf');

    expect(
      find.text('Could not understand that. Please edit and retry.'),
      findsOneWidget,
    );
    expect(find.text('asdf'), findsOneWidget);

    api.on('POST /voice-logs', 200, voiceLogJson());
    await send(
      tester,
      '2 roti, dal and curd for lunch, then walked 30 minutes',
    );
    expect(find.byKey(const Key('log-confirm')), findsOneWidget);
  });

  testWidgets('an empty parse asks for something loggable', (tester) async {
    api.on(
      'POST /voice-logs',
      200,
      voiceLogJson(transcript: 'what should I eat?', entries: []),
    );
    await openLog(tester);
    await send(tester, 'what should I eat?');

    expect(find.textContaining('Nothing to log in that'), findsOneWidget);
    expect(find.byKey(const Key('log-confirm')), findsNothing);
  });

  testWidgets('a second confirm (409) says it was already saved', (
    tester,
  ) async {
    api.on('POST /voice-logs', 200, voiceLogJson());
    api.on('POST /voice-logs/7/confirm', 409, {
      'message': 'This log was already processed.',
    });
    await openLog(tester);
    await send(
      tester,
      '2 roti, dal and curd for lunch, then walked 30 minutes',
    );
    await save(tester);

    expect(find.text('This log was already saved.'), findsOneWidget);
    expect(find.byKey(const Key('log-confirm')), findsNothing);
  });

  testWidgets('a network error on save keeps the card for a retry', (
    tester,
  ) async {
    api.on('POST /voice-logs', 200, voiceLogJson());
    api.on('POST /voice-logs/7/confirm', 500, {'message': 'Server Error'});
    await openLog(tester);
    await send(
      tester,
      '2 roti, dal and curd for lunch, then walked 30 minutes',
    );
    await save(tester);

    expect(find.text('Server Error'), findsOneWidget);
    expect(find.byKey(const Key('log-confirm')), findsOneWidget);

    api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
    await save(tester);
    expect(find.text('Saved to Today'), findsOneWidget);
  });

  testWidgets('Today shows an empty state with a shortcut to Log', (
    tester,
  ) async {
    await pumpApp(tester, api: api, storage: storage);

    expect(find.byKey(const Key('today-empty')), findsOneWidget);
    await tester.ensureVisible(find.text('Log a meal or workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log a meal or workout'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('log-text')), findsOneWidget);
  });
}
