import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  late FakeApi api;
  late MemorySessionStorage storage;

  setUp(() {
    api = FakeApi();
    storage = MemorySessionStorage();
  });

  testWidgets('cold start with no token shows login', (tester) async {
    await pumpApp(tester, api: api, storage: storage);

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(api.calls('GET /me'), isEmpty);
  });

  testWidgets('wrong credentials show the server error under email', (
    tester,
  ) async {
    api.on('POST /auth/login', 422, {
      'message': 'These credentials do not match our records.',
      'errors': {
        'email': ['These credentials do not match our records.'],
      },
    });
    await pumpApp(tester, api: api, storage: storage);

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'wrong-pass',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(
      find.text('These credentials do not match our records.'),
      findsOneWidget,
    );
    expect(storage.token, isNull);
  });

  testWidgets('client-side validation blocks an empty login', (tester) async {
    await pumpApp(tester, api: api, storage: storage);

    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(api.calls('POST /auth/login'), isEmpty);
  });

  testWidgets('login stores the token and opens Today', (tester) async {
    api.on('POST /auth/login', 200, {
      'data': {'token': '1|abc', 'token_type': 'Bearer', 'user': userJson()},
    });
    await pumpApp(tester, api: api, storage: storage);

    await tester.enterText(
      find.byKey(const Key('login-email')),
      ' asha@example.com ',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'secret-pass-1',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Hi Asha 👋'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('API: ok'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('API: ok'), findsOneWidget);
    expect(storage.token, '1|abc');
    expect(api.lastBody('POST /auth/login')['email'], 'asha@example.com');
  });

  testWidgets('reopening the app keeps the user logged in and refreshes /me', (
    tester,
  ) async {
    storage
      ..token = '1|abc'
      ..userJson = jsonEncode(userJson(name: 'Asha (cached)'));
    api.on('GET /me', 200, {'data': userJson(name: 'Asha')});

    await pumpApp(tester, api: api, storage: storage);

    expect(find.text('Hi Asha 👋'), findsOneWidget);
    expect(
      api.calls('GET /me').single.headers['Authorization'],
      'Bearer 1|abc',
    );
  });

  testWidgets('reopening offline still opens the app with the cached user', (
    tester,
  ) async {
    storage
      ..token = '1|abc'
      ..userJson = jsonEncode(userJson(name: 'Asha'));
    api.on('GET /me', 503, {'message': 'down'});

    await pumpApp(tester, api: api, storage: storage);

    expect(find.text('Hi Asha 👋'), findsOneWidget);
    expect(storage.token, '1|abc');
  });

  testWidgets('an expired token on reopen logs the user out', (tester) async {
    storage
      ..token = '1|revoked'
      ..userJson = jsonEncode(userJson());
    api.on('GET /me', 401, {'message': 'Unauthenticated.'});

    await pumpApp(tester, api: api, storage: storage);

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(storage.token, isNull);
    expect(storage.userJson, isNull);
  });

  testWidgets(
    'register sends the device timezone, then onboarding saves and opens Today',
    (tester) async {
      api
        ..on('POST /auth/register', 201, {
          'data': {
            'token': '2|new',
            'token_type': 'Bearer',
            'user': userJson(id: 2),
          },
        })
        ..on('PATCH /me', 200, {'data': userJson(id: 2, heightCm: 165.5)});
      await pumpApp(
        tester,
        api: api,
        storage: storage,
        deviceTimezone: 'Asia/Kolkata',
      );

      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('register-name')), 'Asha');
      await tester.enterText(
        find.byKey(const Key('register-email')),
        'asha@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('register-password')),
        'secret-pass-1',
      );
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      expect(api.lastBody('POST /auth/register')['timezone'], 'Asia/Kolkata');
      expect(find.text('A few basics'), findsOneWidget);
      expect(find.text('Asia/Kolkata'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('profile-height')), '165.5');
      await tester.ensureVisible(find.byKey(const Key('profile-submit')));
      await tester.tap(find.byKey(const Key('profile-submit')));
      await tester.pumpAndSettle();

      final patch = api.lastBody('PATCH /me');
      expect(patch['height_cm'], 165.5);
      expect(patch['timezone'], 'Asia/Kolkata');
      expect(patch['daily_water_goal_ml'], 2500);
      expect(find.text('Hi Asha 👋'), findsOneWidget);
    },
  );

  testWidgets('register shows a taken email from the server', (tester) async {
    api.on('POST /auth/register', 422, {
      'message': 'The email has already been taken.',
      'errors': {
        'email': ['The email has already been taken.'],
      },
    });
    await pumpApp(tester, api: api, storage: storage);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register-name')), 'Asha');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secret-pass-1',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('The email has already been taken.'), findsOneWidget);
  });

  testWidgets('onboarding can be skipped', (tester) async {
    api.on('POST /auth/register', 201, {
      'data': {
        'token': '2|new',
        'token_type': 'Bearer',
        'user': userJson(id: 2),
      },
    });
    await pumpApp(tester, api: api, storage: storage);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register-name')), 'Asha');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'secret-pass-1',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('onboarding-skip')));
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();

    expect(find.text('Hi Asha 👋'), findsOneWidget);
    expect(api.calls('PATCH /me'), isEmpty);
  });

  testWidgets('after a failed login the user can fix the password and retry', (
    tester,
  ) async {
    var attempts = 0;
    api.routes['POST /auth/login'] = (req) {
      attempts++;
      final ok = (req.data as Map)['password'] == 'secret-pass-1';
      return ok
          ? (
              200,
              {
                'data': {
                  'token': '1|abc',
                  'token_type': 'Bearer',
                  'user': userJson(),
                },
              },
            )
          : (
              422,
              {
                'message': 'These credentials do not match our records.',
                'errors': {
                  'email': ['These credentials do not match our records.'],
                },
              },
            );
    };
    await pumpApp(tester, api: api, storage: storage);

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'asha@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'wrong-pass',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(
      find.text('These credentials do not match our records.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('login-password')),
      'secret-pass-1',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Hi Asha 👋'), findsOneWidget);
  });
}
