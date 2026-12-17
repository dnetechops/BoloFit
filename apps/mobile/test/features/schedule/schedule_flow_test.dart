import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../voice_log/fixtures.dart';

Map<String, dynamic> scheduleJson({
  int id = 1,
  String type = 'meal',
  String label = 'Lunch',
  String? time = '13:00',
  List<String> days = const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
  bool active = true,
}) => {
  'id': id,
  'type': type,
  'label': label,
  'time': time,
  'days': days,
  'active': active,
  'updated_at': '2026-12-15T06:00:00+00:00',
};

void main() {
  late FakeApi api;
  late MemorySessionStorage storage;
  late FakeReminderScheduler reminders;

  setUp(() {
    api = FakeApi()..on('GET /me', 200, {'data': userJson()});
    storage = MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    );
    reminders = FakeReminderScheduler();
  });

  Future<void> openSchedule(WidgetTester tester) async {
    await pumpApp(tester, api: api, storage: storage, reminders: reminders);
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();
  }

  testWidgets('signing in loads schedules and plans reminders', (tester) async {
    api.on('GET /schedules', 200, {
      'data': [
        scheduleJson(),
        scheduleJson(
          id: 2,
          type: 'gym',
          label: 'Gym',
          time: '07:00',
          days: ['mon', 'thu'],
        ),
        scheduleJson(id: 3, type: 'water', label: 'Water', time: null),
      ],
    });
    await openSchedule(tester);

    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('13:00 · Every day'), findsOneWidget);
    expect(find.text('07:00 · Mon Thu'), findsOneWidget);
    expect(find.text('No time set. Tap to set one.'), findsOneWidget);

    expect([for (final r in reminders.scheduled) r.id], [10, 21, 24]);
    expect(reminders.timezone, 'Asia/Kolkata');
    expect(reminders.permissionRequests, 0, reason: 'no prompt on launch');
  });

  testWidgets('add a reminder: POST, listed, scheduled, permission asked', (
    tester,
  ) async {
    reminders.granted = false;
    api.routes['POST /schedules'] = (o) => (
      201,
      {
        'data': scheduleJson(
          id: 9,
          type: (o.data as Map)['type'] as String,
          label: (o.data as Map)['label'] as String,
          time: (o.data as Map)['time'] as String,
          days: [...((o.data as Map)['days'] as List).cast<String>()],
        ),
      },
    );
    await openSchedule(tester);
    expect(find.text('No reminders yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('schedule-add')));
    await tester.pumpAndSettle();
    expect(find.text('New reminder'), findsOneWidget);

    await tester.tap(find.byKey(const Key('schedule-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gym').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('schedule-label')), 'Leg day');
    await tester.tap(find.text('Weekdays'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('schedule-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('POST /schedules'), {
      'type': 'gym',
      'label': 'Leg day',
      'time': '07:00',
      'days': ['mon', 'tue', 'wed', 'thu', 'fri'],
    });
    expect(find.text('New reminder'), findsNothing, reason: 'sheet closed');
    expect(find.text('07:00 · Weekdays'), findsOneWidget);
    expect(reminders.permissionRequests, 1);
    expect(reminders.scheduled, hasLength(5));
  });

  testWidgets('permission denied: saved anyway, banner explains', (
    tester,
  ) async {
    reminders
      ..granted = false
      ..grantOnRequest = false;
    api.on('GET /schedules', 200, {
      'data': [scheduleJson(active: false)],
    });
    api.on('PATCH /schedules/1', 200, {'data': scheduleJson()});
    await openSchedule(tester);
    expect(find.byKey(const Key('notifications-off')), findsNothing);

    await tester.tap(find.byKey(const Key('schedule-switch-1')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /schedules/1'), {'active': true});
    expect(reminders.permissionRequests, 1);
    expect(reminders.scheduled, isEmpty);
    expect(find.byKey(const Key('notifications-off')), findsOneWidget);
  });

  testWidgets('switching a reminder off unschedules it', (tester) async {
    api.on('GET /schedules', 200, {
      'data': [scheduleJson()],
    });
    api.on('PATCH /schedules/1', 200, {'data': scheduleJson(active: false)});
    await openSchedule(tester);
    expect(reminders.scheduled, hasLength(1));

    await tester.tap(find.byKey(const Key('schedule-switch-1')));
    await tester.pumpAndSettle();

    expect(api.lastBody('PATCH /schedules/1'), {'active': false});
    expect(reminders.scheduled, isEmpty);
    final sw = tester.widget<Switch>(
      find.byKey(const Key('schedule-switch-1')),
    );
    expect(sw.value, isFalse);
  });

  testWidgets('edit shows server 422 on the field and keeps the sheet', (
    tester,
  ) async {
    api.on('GET /schedules', 200, {
      'data': [scheduleJson()],
    });
    api.on('PATCH /schedules/1', 422, {
      'message': 'The label field must not be greater than 50 characters.',
      'errors': {
        'label': ['The label field must not be greater than 50 characters.'],
      },
    });
    await openSchedule(tester);

    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();
    expect(find.text('Edit reminder'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-save')));
    await tester.pumpAndSettle();

    expect(
      find.text('The label field must not be greater than 50 characters.'),
      findsOneWidget,
    );
    expect(find.text('Edit reminder'), findsOneWidget);
    expect(api.lastBody('PATCH /schedules/1')['time'], '13:00');
  });

  testWidgets('no days picked is caught before sending', (tester) async {
    await openSchedule(tester);
    await tester.tap(find.byKey(const Key('schedule-add')));
    await tester.pumpAndSettle();
    for (final d in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']) {
      await tester.tap(find.byKey(Key('day-$d')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('schedule-save')));
    await tester.pumpAndSettle();

    expect(find.text('Pick at least one day'), findsOneWidget);
    expect(api.calls('POST /schedules'), isEmpty);
  });

  testWidgets('delete asks first, then DELETEs and unschedules', (
    tester,
  ) async {
    api.on('GET /schedules', 200, {
      'data': [scheduleJson()],
    });
    api.on('DELETE /schedules/1', 204);
    await openSchedule(tester);

    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('schedule-delete')));
    await tester.tap(find.byKey(const Key('schedule-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete reminder?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-delete-confirm')));
    await tester.pumpAndSettle();

    expect(api.calls('DELETE /schedules/1'), hasLength(1));
    expect(find.text('No reminders yet'), findsOneWidget);
    expect(reminders.scheduled, isEmpty);
  });

  testWidgets('logging out cancels every reminder on the phone', (
    tester,
  ) async {
    api.on('GET /schedules', 200, {
      'data': [scheduleJson()],
    });
    api.on('POST /auth/logout', 204);
    await pumpApp(tester, api: api, storage: storage, reminders: reminders);
    expect(reminders.scheduled, hasLength(1));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('logout')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-confirm')));
    await tester.pumpAndSettle();

    expect(reminders.cancelAllCalls, 1);
    expect(reminders.scheduled, isEmpty);
  });

  testWidgets('tapping a reminder opens the Log tab', (tester) async {
    await pumpApp(tester, api: api, storage: storage, reminders: reminders);
    expect(find.byKey(const Key('log-text')), findsNothing);

    reminders.tapController.add('/log');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('log-text')), findsOneWidget);
  });

  testWidgets('a reminder confirmed by voice reloads and re-plans', (
    tester,
  ) async {
    api.on(
      'POST /voice-logs',
      200,
      voiceLogJson(
        transcript: 'remind me to drink water at 11',
        entries: [],
        scheduleChanges: [
          {
            'action': 'add',
            'type': 'water',
            'label': 'Water',
            'time': '11:00',
            'days': ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
          },
        ],
      ),
    );
    api.on('POST /voice-logs/7/confirm', 201, confirmedJson());
    await pumpApp(tester, api: api, storage: storage, reminders: reminders);
    expect(api.calls('GET /schedules'), hasLength(1));

    api.on('GET /schedules', 200, {
      'data': [
        scheduleJson(id: 5, type: 'water', label: 'Water', time: '11:00'),
      ],
    });
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('log-text')),
      'remind me to drink water at 11',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('log-send')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('log-confirm')));
    await tester.tap(find.byKey(const Key('log-confirm')));
    await tester.pumpAndSettle();

    expect(api.calls('GET /schedules'), hasLength(2));
    expect([for (final r in reminders.scheduled) r.id], [50]);
  });
}
