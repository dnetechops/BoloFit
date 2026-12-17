import 'dart:convert';

import 'package:bolofit/features/account/domain/privacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Future<(FakeApi, FakeDeviceActions, MemorySessionStorage)> _openPrivacy(
  WidgetTester tester,
) async {
  final api = FakeApi()..on('GET /me', 200, {'data': userJson()});
  final device = FakeDeviceActions();
  final storage = MemorySessionStorage(
    token: '1|abc',
    userJson: jsonEncode(userJson()),
  );
  await pumpApp(tester, api: api, storage: storage, device: device);
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.byKey(const Key('profile-privacy')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(const Key('profile-privacy')));
  await tester.pumpAndSettle();
  return (api, device, storage);
}

/// Scrolls [key] into view clear of the tab bar, then taps it.
Future<void> _tapInList(WidgetTester tester, Key key) async {
  final list = find.byType(Scrollable).last;
  await tester.scrollUntilVisible(find.byKey(key), 200, scrollable: list);
  await tester.drag(list, const Offset(0, -150));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
}

void main() {
  test('policy URL comes from the API host', () {
    expect(
      privacyPolicyUrl('https://api.bolofit.app/api/v1').toString(),
      'https://api.bolofit.app/privacy',
    );
    expect(
      privacyPolicyUrl('http://10.0.2.2:8000/api/v1').toString(),
      'http://10.0.2.2:8000/privacy',
    );
    expect(
      exportFileName('Bolo Fit', DateTime(2026, 3, 5)),
      'bolo-fit-export-2026-03-05.json',
    );
  });

  testWidgets('shows what we do with data and opens the full policy', (
    tester,
  ) async {
    final (_, device, _) = await _openPrivacy(tester);

    expect(find.text('Privacy & data'), findsOneWidget);
    expect(find.text('Your voice'), findsOneWidget);
    await _tapInList(tester, const Key('privacy-policy'));
    await tester.pumpAndSettle();

    expect(device.opened.single.toString(), 'http://api.test/privacy');
  });

  testWidgets('export hands a pretty JSON file to the share sheet', (
    tester,
  ) async {
    final (api, device, _) = await _openPrivacy(tester);
    api.on('GET /me/export', 200, {
      'data': {'format_version': 1, 'meals': <Object>[]},
    });

    await _tapInList(tester, const Key('privacy-export'));
    await tester.pumpAndSettle();

    final (name, json) = device.shared.single;
    expect(name, matches(RegExp(r'^bolofit-export-\d{4}-\d{2}-\d{2}\.json$')));
    expect(jsonDecode(json), {'format_version': 1, 'meals': <Object>[]});
    expect(json, contains('\n  "format_version": 1'));
  });

  testWidgets('export failure shows a message', (tester) async {
    final (api, device, _) = await _openPrivacy(tester);
    api.on('GET /me/export', 429, {'message': 'Too Many Attempts.'});

    await _tapInList(tester, const Key('privacy-export'));
    await tester.pumpAndSettle();

    expect(device.shared, isEmpty);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('wrong password keeps the account', (tester) async {
    final (api, _, storage) = await _openPrivacy(tester);
    api.on('DELETE /me', 422, {
      'message': 'That password is not right.',
      'errors': {
        'password': ['That password is not right.'],
      },
    });

    await _tapInList(tester, const Key('privacy-delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your password'), findsOneWidget);
    expect(api.calls('DELETE /me'), isEmpty);

    await tester.enterText(find.byKey(const Key('delete-password')), 'nope');
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();

    expect(api.lastBody('DELETE /me'), {'password': 'nope'});
    expect(find.text('That password is not right.'), findsOneWidget);
    expect(storage.token, '1|abc');
  });

  testWidgets('delete account signs out and cancels reminders', (tester) async {
    final reminders = FakeReminderScheduler();
    final api = FakeApi()
      ..on('GET /me', 200, {'data': userJson()})
      ..on('DELETE /me', 204);
    final storage = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
    await pumpApp(tester, api: api, storage: storage, reminders: reminders);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile-privacy')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('profile-privacy')));
    await tester.pumpAndSettle();

    await _tapInList(tester, const Key('privacy-delete'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('delete-password')), 'secret');
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();

    expect(api.calls('DELETE /me'), hasLength(1));
    expect(storage.token, isNull);
    expect(storage.userJson, isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Log in'), findsWidgets, reason: 'back at sign-in');
    expect(reminders.cancelAllCalls, greaterThan(0));
  });
}
