import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// M31: four tabs (Home, Nutrition, Health, Profile) and where the old tabs went.
void main() {
  late FakeApi api;
  late MemorySessionStorage storage;

  setUp(() {
    api = FakeApi()
      ..on('GET /me', 200, {'data': userJson()})
      ..on('GET /dashboard/today', 200, {
        'data': dashboardJson(
          kcalIn: 568,
          waterMl: 750,
          macros: [
            nutrientJson(
              'protein',
              'Protein',
              'g',
              17.96,
              counted: 2,
              total: 3,
            ),
            nutrientJson('carbs', 'Carbs', 'g', 57.46, counted: 2, total: 3),
            nutrientJson('fat', 'Fat', 'g', 11.17, counted: 2, total: 3),
          ],
          mealsBySlot: [
            {
              'slot': 'lunch',
              'kcal_total': 568,
              'kcal_incomplete': false,
              'meals': <Object>[],
            },
          ],
        ),
      })
      ..on('GET /weeks/today', 200, {'data': weekJson()})
      ..on('GET /schedules', 200, {'data': <Object>[]});
    storage = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
  });

  testWidgets('Nutrition shows today so far by meal slot', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await tapTab(tester, 'Nutrition');
    await tester.pumpAndSettle();

    final card = find.byKey(const Key('nutrition-today'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    Finder inCard(String t) =>
        find.descendant(of: card, matching: find.text(t));
    expect(inCard('568 kcal eaten'), findsOneWidget);
    expect(inCard('Breakfast'), findsOneWidget);
    expect(inCard('568 kcal'), findsOneWidget);
    expect(inCard('Not logged'), findsNWidgets(3));
    expect(inCard('750 of 2500 ml'), findsOneWidget);
    // Macros: amounts with "+" because one food had no data; no targets.
    expect(inCard('18+ g'), findsOneWidget);
    expect(inCard('57.5+ g'), findsOneWidget);
    expect(inCard('11.2+ g'), findsOneWidget);
    expect(inCard('Protein'), findsOneWidget);
    expect(
      find.textContaining('some foods have no protein, carbs or fat data'),
      findsOneWidget,
    );
  });

  testWidgets('Home opens This week', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await openWeek(tester);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Week'), findsOneWidget);
  });

  testWidgets('Home bell opens Reminders', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await openReminders(tester);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Reminders'), findsOneWidget);
  });

  testWidgets('Health tab opens the health screen', (tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await tapTab(tester, 'Health');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Health'), findsOneWidget);
    expect(find.byKey(const Key('health-disclaimer')), findsOneWidget);
  });
}
