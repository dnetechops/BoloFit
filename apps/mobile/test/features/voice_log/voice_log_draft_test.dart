import 'package:bolofit/features/voice_log/domain/draft_validators.dart';
import 'package:bolofit/features/voice_log/domain/voice_log_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  VoiceLogDraft parse(Map<String, dynamic> body) =>
      VoiceLogDraft.fromJson(body['data'] as Map<String, dynamic>);

  test('reads a multi-entry draft', () {
    final d = parse(voiceLogJson());

    expect(d.id, 7);
    expect(d.entries, hasLength(2));
    final meal = d.entries[0] as MealDraft;
    expect(meal.slot, 'lunch');
    expect(meal.items.map((i) => i.name), ['roti', 'dal', 'curd']);
    expect(meal.kcalKnown, 490);
    expect(meal.kcalIncomplete, isFalse);
    final walk = d.entries[1] as ExerciseDraft;
    expect(walk.name, 'walking');
    expect(walk.durationMin, 30);
  });

  test(
    'quantity edits rescale calories; name or unit edits defer to the server',
    () {
      final roti = FoodItemDraft.fromJson(item('roti', 2, 'piece', kcal: 240));
      expect(roti.status, KcalStatus.estimated);
      expect(roti.withQty(3).kcal, 360);
      expect(roti.withQty(null).kcal, 120); // null qty = 1 serving

      final renamed = roti.withName('paratha');
      expect(renamed.kcal, isNull);
      expect(renamed.status, KcalStatus.onSave);
      expect(roti.withName(' roti ').status, KcalStatus.estimated);
      expect(roti.withUnit('plate').status, KcalStatus.onSave);
    },
  );

  test('unknown food is flagged, never guessed', () {
    final d = parse(
      voiceLogJson(
        entries: [
          entryJson({
            'meal_slot': 'dinner',
            'food_items': [
              item('quinoa bowl', 1, 'bowl'),
              item('banana', 1, 'piece', kcal: 105),
            ],
          }),
        ],
      ),
    );
    final meal = d.entries.single as MealDraft;

    expect(meal.items[0].status, KcalStatus.notFound);
    expect(meal.items[0].kcal, isNull);
    expect(meal.kcalKnown, 105);
    expect(meal.kcalIncomplete, isTrue);
  });

  test('confirm body has the strict schema shape, no client kcal, only enabled reminders', () {
    final d = parse(
      voiceLogJson(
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
            'days': <String>[],
          },
        ],
      ),
    );
    final edited = d.copyWith(
      scheduleChanges: [
        d.scheduleChanges[0],
        d.scheduleChanges[1].withEnabled(false),
      ],
    );

    final body = edited.toConfirmJson()['draft'] as Map<String, dynamic>;
    final entries = body['entries'] as List;
    final meal = entries[0] as Map<String, dynamic>;
    expect(
      meal.keys,
      containsAll([
        'type',
        'logged_at',
        'meal_slot',
        'food_items',
        'exercise_name',
        'water_ml',
        'sleep_hours',
        'note',
      ]),
    );
    expect(meal['logged_at'], '2026-12-14T13:00');
    expect((meal['food_items'] as List).first, {
      'name': 'roti',
      'qty': 2.0,
      'unit': 'piece',
    });
    expect((entries[1] as Map)['exercise_name'], 'walking');
    expect(body['schedule_changes'], hasLength(1));
    expect(
      d.scheduleChanges[0].summary,
      'Change Gym reminder: 07:00, Mon Wed Fri',
    );
  });

  test('ignores entry types it does not know', () {
    final d = parse(
      voiceLogJson(
        entries: [
          entryJson({'type': 'mood'}),
        ],
      ),
    );
    expect(d.entries, isEmpty);
  });

  test('field validators match the server limits', () {
    expect(validateFoodName(' '), isNotNull);
    expect(validateQty(''), isNull);
    expect(validateQty('0'), isNotNull);
    expect(validateQty('1,5'), isNull);
    expect(validateSets('2.5'), 'Whole number');
    expect(validateWaterMl(''), 'Required');
    expect(validateSleepHours('30'), 'Between 0.25 and 24 h');
    expect(parseInt('3'), 3);
  });

  test('a suggestion keeps its per-unit kcal through qty edits', () {
    final item = FoodItemDraft.fromJson({
      'name': 'biriyani',
      'qty': 2,
      'unit': 'plate',
      'kcal': null,
      'kcal_source': 'unmatched',
      'suggestion': {'name': 'biryani', 'kcal': 900},
    });
    expect(item.suggestion?.kcalPerQty, 450);

    final accepted = item.withQty(3).acceptSuggestion();
    expect(accepted.name, 'biryani');
    expect(accepted.kcal, 1350);
    expect(accepted.status, KcalStatus.estimated);
    expect(accepted.suggestion, isNull);
    expect(accepted.revision, 1);
    expect(item.withName('pulao').suggestion, isNull);
    expect(item.withUnit('bowl').suggestion, isNull);
  });
}
