import 'dart:convert';

import 'package:bolofit/features/health_profile/data/report_scanner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

final _catalog = [
  {
    'key': 'vitamin_d',
    'name': 'Vitamin D (25-OH)',
    'group': 'vitamins',
    'standard_unit': 'ng/mL',
    'units': ['ng/mL', 'nmol/L'],
  },
  {
    'key': 'vitamin_b12',
    'name': 'Vitamin B12',
    'group': 'vitamins',
    'standard_unit': 'pg/mL',
    'units': ['pg/mL', 'pmol/L'],
  },
];

Map<String, dynamic> _saved(int id, String marker) => {
  'id': id,
  'marker': marker,
  'value': 18.4,
  'unit': 'ng/mL',
  'value_std': 18.4,
  'standard_unit': 'ng/mL',
  'ref_low': 30,
  'ref_high': 100,
  'flag': 'below',
  'taken_on': '2026-12-12',
  'lab_name': null,
  'note': null,
  'source': 'scan',
};

final _report = ocrRows([
  'City Diagnostics',
  'Sample Collected On : 12/12/2026 08:15',
  'Vitamin D, 25 - Hydroxy (CLIA)   18.4   ng/mL   30 - 100',
  'Vitamin B12   245   211 - 911',
  'Platelet count   2.5   lakhs/cumm',
]);

Future<(FakeApi, FakeReportScanner)> _open(
  WidgetTester tester, {
  List<dynamic>? lines,
  Object? error,
}) async {
  final api = FakeApi()
    ..on('GET /me', 200, {'data': userJson()})
    ..on('GET /biomarkers', 200, {'data': _catalog})
    ..on('GET /health-profile/consent', 200, {
      'data': {
        'purpose': 'lab_results',
        'granted': true,
        'granted_at': '2026-12-14T10:00:00+05:30',
        'policy_version': '2026-12-18',
        'current_version': '2026-12-18',
      },
    })
    ..on('GET /body-measurements', 200, {'data': <Object>[]})
    ..on('GET /lab-results', 200, {'data': <Object>[]});
  final scanner = FakeReportScanner(lines: _report, error: error);
  if (lines != null) scanner.lines = lines.cast();
  await pumpApp(
    tester,
    api: api,
    storage: MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    ),
    scanner: scanner,
    now: DateTime(2026, 12, 15, 10),
  );
  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.byKey(const Key('profile-health')),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(find.byKey(const Key('profile-health')));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.byKey(const Key('lab-scan')),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  return (api, scanner);
}

Future<void> _scan(
  WidgetTester tester, {
  Key source = const Key('scan-photos'),
}) async {
  await tester.tap(find.byKey(const Key('lab-scan')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(source));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('scan, check, fix the missing unit, save as scanned', (
    tester,
  ) async {
    final (api, scanner) = await _open(tester);
    await tester.tap(find.byKey(const Key('lab-scan')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('never uploaded'),
      findsOneWidget,
      reason: 'the privacy promise is shown before the camera opens',
    );
    await tester.tap(find.byKey(const Key('scan-camera')));
    await tester.pumpAndSettle();
    expect(scanner.sources, [ScanSource.camera]);

    // Found: Vitamin D and B12 (no unit printed). Platelets aren't tracked.
    expect(find.text('Check scanned results'), findsOneWidget);
    expect(find.byKey(const Key('scan-row-vitamin_d')), findsOneWidget);
    expect(find.byKey(const Key('scan-row-vitamin_b12')), findsOneWidget);
    expect(find.textContaining('Platelet'), findsNothing);
    expect(find.text('12 Dec 2026'), findsOneWidget);
    expect(find.text('From the report'), findsOneWidget);
    final value = tester.widget<TextFormField>(
      find.byKey(const Key('scan-value-vitamin_d')),
    );
    expect(value.controller!.text, '18.4');

    // B12's unit wasn't on the report: saving asks for it, sends nothing.
    await tester.tap(find.byKey(const Key('scan-save')));
    await tester.pumpAndSettle();
    expect(find.text('Pick the unit'), findsOneWidget);
    expect(api.calls('POST /lab-results'), isEmpty);

    // Fix the misread B12 value, pick its unit.
    await tester.enterText(
      find.byKey(const Key('scan-value-vitamin_b12')),
      '254',
    );
    await tester.tap(find.byKey(const Key('scan-unit-vitamin_b12')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('pg/mL').last);
    await tester.pumpAndSettle();

    api.on('POST /lab-results', 201, {'data': _saved(1, 'vitamin_d')});
    await tester.tap(find.byKey(const Key('scan-save')));
    await tester.pumpAndSettle();

    final posts = [
      for (final r in api.calls('POST /lab-results')) r.data as Map,
    ];
    expect(posts, hasLength(2));
    expect(posts[0], {
      'marker': 'vitamin_d',
      'value': 18.4,
      'unit': 'ng/mL',
      'taken_on': '2026-12-12',
      'ref_low': 30.0,
      'ref_high': 100.0,
      'lab_name': null,
      'note': null,
      'source': 'scan',
    });
    expect(
      (posts[1]['marker'], posts[1]['value'], posts[1]['unit']),
      ('vitamin_b12', 254.0, 'pg/mL'),
    );
    expect(find.text('Saved 2 results'), findsOneWidget);
    expect(find.text('Check scanned results'), findsNothing);
  });

  testWidgets('unticked values are not saved; server errors show on the row', (
    tester,
  ) async {
    final (api, _) = await _open(tester);
    await _scan(tester);
    await tester.tap(find.byKey(const Key('scan-include-vitamin_b12')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan-value-vitamin_b12')), findsNothing);
    expect(find.text('Save 1 result'), findsOneWidget);

    api.on('POST /lab-results', 422, {
      'message': 'Invalid',
      'errors': {
        'value': ['Check the value.'],
      },
    });
    await tester.tap(find.byKey(const Key('scan-save')));
    await tester.pumpAndSettle();
    expect(find.text('Check the value.'), findsOneWidget);
    expect(find.text('Check scanned results'), findsOneWidget);

    api.on('POST /lab-results', 201, {'data': _saved(1, 'vitamin_d')});
    await tester.tap(find.byKey(const Key('scan-save')));
    await tester.pumpAndSettle();
    expect(api.calls('POST /lab-results'), hasLength(2));
    expect(
      api.calls('POST /lab-results').map((r) => (r.data as Map)['marker']),
      everyElement('vitamin_d'),
    );
    expect(find.text('Saved 1 result'), findsOneWidget);
  });

  testWidgets('nothing recognised: say so and offer to add by hand', (
    tester,
  ) async {
    await _open(tester, lines: ocrRows(['Platelet count 2.5 lakhs/cumm']));
    await _scan(tester);
    expect(find.byKey(const Key('scan-empty')), findsOneWidget);
    expect(find.textContaining("any tests we track"), findsOneWidget);

    await tester.tap(find.byKey(const Key('scan-add-manually')));
    await tester.pumpAndSettle();
    expect(find.text('Add lab result'), findsOneWidget);
  });

  testWidgets('backing out of the camera changes nothing', (tester) async {
    final (api, scanner) = await _open(tester);
    scanner.lines = null;
    await _scan(tester, source: const Key('scan-camera'));
    expect(find.text('Check scanned results'), findsNothing);
    expect(api.calls('POST /lab-results'), isEmpty);
  });

  testWidgets('no OCR on this device: explain, keep manual entry', (
    tester,
  ) async {
    await _open(tester, error: const ScanUnavailableException());
    await _scan(tester);
    expect(find.textContaining("Scanning isn't available"), findsOneWidget);
    expect(find.byKey(const Key('lab-add')), findsOneWidget);
  });

  testWidgets('a PDF report goes to the same check screen', (tester) async {
    final (_, scanner) = await _open(tester);
    await _scan(tester, source: const Key('scan-pdf'));

    expect(scanner.sources, [ScanSource.pdf]);
    expect(find.text('Check scanned results'), findsOneWidget);
    expect(find.byKey(const Key('scan-row-vitamin_d')), findsOneWidget);
  });

  testWidgets('a locked PDF asks for the password, again if wrong', (
    tester,
  ) async {
    final (_, scanner) = await _open(tester);
    scanner.password = 'ASHA1990';
    await _scan(tester, source: const Key('scan-pdf'));

    expect(find.text('This PDF has a password'), findsOneWidget);
    expect(find.text('Wrong password. Try again.'), findsNothing);
    await tester.enterText(find.byKey(const Key('pdf-password')), 'asha');
    await tester.tap(find.byKey(const Key('pdf-password-open')));
    await tester.pumpAndSettle();

    expect(find.text('Wrong password. Try again.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pdf-password')), 'ASHA1990');
    await tester.tap(find.byKey(const Key('pdf-password-open')));
    await tester.pumpAndSettle();

    expect(scanner.typed, ['asha', 'ASHA1990']);
    expect(find.text('Check scanned results'), findsOneWidget);
  });

  testWidgets('cancelling the password changes nothing', (tester) async {
    final (api, scanner) = await _open(tester);
    scanner.password = 'secret';
    await _scan(tester, source: const Key('scan-pdf'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Check scanned results'), findsNothing);
    expect(api.calls('POST /lab-results'), isEmpty);
  });

  testWidgets('a damaged PDF says so', (tester) async {
    await _open(tester, error: const UnreadablePdfException());
    await _scan(tester, source: const Key('scan-pdf'));
    expect(find.textContaining("Couldn't open that PDF"), findsOneWidget);
  });
}
