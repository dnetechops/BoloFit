import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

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

  Future<void> openProfile(WidgetTester tester) async {
    await pumpApp(tester, api: api, storage: storage);
    await tapTab(tester, 'Profile');
    await tester.pumpAndSettle();
  }

  testWidgets('bottom nav has the four tabs, no Community', (tester) async {
    await pumpApp(tester, api: api, storage: storage);

    final nav = find.byType(NavigationDestination);
    expect(nav, findsNWidgets(4));
    for (final tab in ['Home', 'Nutrition', 'Health', 'Profile']) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Community'), findsNothing);
    await tapTab(tester, 'Nutrition');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('log-text')), findsOneWidget);
  });

  testWidgets('edit profile saves and shows the new values', (tester) async {
    api.on('PATCH /me', 200, {'data': userJson(name: 'Asha K', heightCm: 170)});
    await openProfile(tester);

    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-name')), 'Asha K');
    await tester.enterText(find.byKey(const Key('profile-height')), '170');
    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /me')['name'], 'Asha K');
    expect(api.lastBody('PATCH /me')['height_cm'], 170);
    expect(find.text('Asha K'), findsOneWidget);
    expect(find.text('170 cm'), findsOneWidget);
    expect(jsonDecode(storage.userJson!)['name'], 'Asha K');
  });

  testWidgets('invalid values are caught before calling the API', (
    tester,
  ) async {
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('profile-height')), '10');
    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Between 50 and 272 cm'), findsOneWidget);
    expect(api.calls('PATCH /me'), isEmpty);
  });

  testWidgets('logout revokes the token and returns to login', (tester) async {
    api.on('POST /auth/logout', 204);
    await openProfile(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('logout')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-confirm')));
    await tester.pumpAndSettle();

    expect(
      api.calls('POST /auth/logout').single.headers['Authorization'],
      'Bearer 1|abc',
    );
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('logout still signs out locally when offline', (tester) async {
    api.on('POST /auth/logout', 503);
    await openProfile(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('logout')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('any 401 logs the user out', (tester) async {
    api.on('PATCH /me', 401, {'message': 'Unauthenticated.'});
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('a server 422 is shown and a corrected form can be resubmitted', (
    tester,
  ) async {
    var calls = 0;
    api.routes['PATCH /me'] = (req) {
      calls++;
      return calls == 1
          ? (
              422,
              {
                'message': 'The weight kg field must be between 20 and 400.',
                'errors': {
                  'weight_kg': [
                    'The weight kg field must be between 20 and 400.',
                  ],
                },
              },
            )
          : (200, {'data': userJson()});
    };
    await openProfile(tester);
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();
    expect(
      find.text('The weight kg field must be between 20 and 400.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byKey(const Key('profile-submit')));
    await tester.tap(find.byKey(const Key('profile-submit')));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Profile saved'), findsOneWidget);
  });
}
