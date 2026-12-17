import 'dart:convert';

import 'package:bolofit/core/auth/auth_user.dart';
import 'package:bolofit/features/history/domain/week.dart';
import 'package:bolofit/features/profile/domain/profile_update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _target({
  int? value = 2000,
  bool custom = false,
  int? suggested = 2000,
  List<String> missing = const [],
}) => {
  'value': value,
  'custom': custom,
  'suggested': suggested,
  'activity_level': 'light',
  'missing': missing,
};

Map<String, dynamic> _user({int? goal, Map<String, dynamic>? target}) => {
  ...userJson(),
  'weight_kg': 62.0,
  'height_cm': 165.0,
  'date_of_birth': '1994-03-01',
  'sex': 'female',
  'activity_level': 'light',
  'daily_kcal_goal': goal,
  'kcal_target': target ?? _target(),
};

Future<FakeApi> _pump(
  WidgetTester tester,
  Map<String, dynamic> user, {
  void Function(FakeApi)? routes,
}) async {
  final api = FakeApi()..on('GET /me', 200, {'data': user});
  routes?.call(api);
  await pumpApp(
    tester,
    api: api,
    storage: MemorySessionStorage(token: '1|abc', userJson: jsonEncode(user)),
  );
  return api;
}

void main() {
  group('pure', () {
    test('the line says whose number it is, or what is missing', () {
      expect(
        kcalTargetLine(KcalTarget.fromJson(_target())),
        'Estimate: 2,000 kcal a day (what you burn on a typical day)',
      );
      expect(
        kcalTargetLine(KcalTarget.fromJson(_target(value: 1800, custom: true))),
        'Your goal: 1,800 kcal a day',
      );
      expect(
        kcalTargetLine(
          KcalTarget.fromJson(
            _target(value: null, suggested: null, missing: ['adult']),
          ),
        ),
        startsWith('No estimate under 18'),
      );
      expect(kcalTargetLine(null), startsWith('Add weight, height'));
    });

    test('AuthUser keeps the goal through the session cache', () {
      final u = AuthUser.fromJson(_user(goal: 1800));
      final back = AuthUser.fromJson(u.toJson());
      expect(back.dailyKcalGoal, 1800);
      expect(back.kcalTarget!.value, 2000);
    });

    test('week summary lines are plain counts', () {
      const s = WeekSummary(
        daysSoFar: 4,
        daysWithMeals: 3,
        daysWithExercise: 1,
        exerciseMinTotal: 45,
        stepsTotal: 31250,
      );
      expect(s.lines, [
        'Meals logged 3 of 4 days',
        'Exercised 1 of 4 days, 45 min in all',
        '31,250 steps in all',
      ]);
    });
  });

  testWidgets('profile shows the estimate; the form sets and clears a goal', (
    tester,
  ) async {
    final api = await _pump(tester, _user());
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-kcal-goal')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('2,000 kcal'), findsOneWidget);
    expect(find.textContaining('Estimate: 2,000'), findsOneWidget);

    api.on('PATCH /me', 200, {
      'data': _user(goal: 1800, target: _target(value: 1800, custom: true)),
    });
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-edit')),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('profile-kcal')));
    expect(find.textContaining('not medical or diet advice'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-kcal')), '1800');
    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();

    final body = api.lastBody('PATCH /me');
    expect(body['daily_kcal_goal'], 1800);
    expect(body['activity_level'], 'light');
  });

  testWidgets('an empty goal field sends null (back to the estimate)', (
    tester,
  ) async {
    final api = await _pump(tester, _user(goal: 1800));
    api.on('PATCH /me', 200, {'data': _user()});
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('profile-kcal')));
    await tester.enterText(find.byKey(const Key('profile-kcal')), '');
    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();
    expect(api.lastBody('PATCH /me').containsKey('daily_kcal_goal'), isTrue);
    expect(api.lastBody('PATCH /me')['daily_kcal_goal'], isNull);
  });

  testWidgets('Today shows eaten of goal', (tester) async {
    await _pump(
      tester,
      _user(),
      routes: (api) => api.on('GET /dashboard/today', 200, {
        'data': {
          ...dashboardJson(kcalIn: 540, activeKcal: 210),
          'kcal_goal': 2000,
        },
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('of 2,000 kcal · 210 burned'), findsOneWidget);
  });

  testWidgets('Week: goal in the chart title, a line, and a plain summary', (
    tester,
  ) async {
    await _pump(
      tester,
      _user(),
      routes: (api) => api.on('GET /weeks/today', 200, {
        'data': {
          ...weekJson(
            days: {
              0: {'kcal_in': 1500, 'meals': 2},
            },
          ),
          'kcal_goal': 2000,
          'summary': {
            'days_so_far': 2,
            'days_with_meals': 1,
            'days_with_exercise': 0,
            'exercise_min_total': 0,
            'steps_total': null,
          },
        },
      }),
    );
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('Calories in · goal 2,000'), findsOneWidget);
    expect(find.byKey(const Key('week-kcal-goal-line')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('week-summary')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Meals logged 1 of 2 days'), findsOneWidget);
    expect(find.text('Exercised 0 of 2 days'), findsOneWidget);
  });
}
