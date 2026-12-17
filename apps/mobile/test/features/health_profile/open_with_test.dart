import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _pdf = '/cache/incoming/report-1.pdf';

final _catalog = [
  {
    'key': 'vitamin_d',
    'name': 'Vitamin D (25-OH)',
    'group': 'vitamins',
    'standard_unit': 'ng/mL',
    'units': ['ng/mL', 'nmol/L'],
  },
];

Map<String, dynamic> _consent(bool granted) => {
  'purpose': 'lab_results',
  'granted': granted,
  'granted_at': granted ? '2026-12-14T10:00:00+05:30' : null,
  'policy_version': granted ? '2026-12-18' : null,
  'current_version': '2026-12-18',
};

Future<(FakeApi, FakeReportScanner, FakeIncomingFiles)> _start(
  WidgetTester tester, {
  String? waiting,
  bool consent = true,
}) async {
  final api = FakeApi()
    ..on('GET /me', 200, {'data': userJson()})
    ..on('GET /biomarkers', 200, {'data': _catalog})
    ..on('GET /health-profile/consent', 200, {'data': _consent(consent)})
    ..on('GET /body-measurements', 200, {'data': <Object>[]})
    ..on('GET /lab-results', 200, {'data': <Object>[]});
  final scanner = FakeReportScanner(
    lines: ocrRows([
      'Collected On: 12/12/2026',
      'Vitamin D (25-OH)  21.4  ng/mL  30 - 100',
    ]),
  );
  final incoming = FakeIncomingFiles(waiting: waiting);
  await pumpApp(
    tester,
    api: api,
    storage: MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    ),
    scanner: scanner,
    incoming: incoming,
    now: DateTime(2026, 12, 15, 10),
  );
  await tester.pumpAndSettle();
  return (api, scanner, incoming);
}

void main() {
  testWidgets('a PDF that opened the app goes straight to the check screen', (
    tester,
  ) async {
    final (_, scanner, _) = await _start(tester, waiting: _pdf);

    expect(scanner.readPaths, [_pdf]);
    expect(find.text('Check scanned results'), findsOneWidget);
    expect(find.byKey(const Key('scan-row-vitamin_d')), findsOneWidget);
    expect(find.text('12 Dec 2026'), findsOneWidget);
  });

  testWidgets('a PDF shared while the app is open does the same', (
    tester,
  ) async {
    final (_, scanner, incoming) = await _start(tester);
    expect(find.text('Check scanned results'), findsNothing);

    incoming.arrive(_pdf);
    await tester.pumpAndSettle();

    expect(scanner.readPaths, [_pdf]);
    expect(find.text('Check scanned results'), findsOneWidget);
  });

  testWidgets('a locked shared PDF asks for its password', (tester) async {
    final (api, scanner, incoming) = await _start(tester);
    scanner.password = 'ASHA1990';
    incoming.arrive(_pdf);
    await tester.pumpAndSettle();

    expect(find.text('This PDF has a password'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pdf-password')), 'ASHA1990');
    await tester.tap(find.byKey(const Key('pdf-password-open')));
    await tester.pumpAndSettle();
    expect(find.text('Check scanned results'), findsOneWidget);
  });

  testWidgets('without lab consent: asks; saying no deletes the file unread', (
    tester,
  ) async {
    final (_, scanner, incoming) = await _start(
      tester,
      waiting: _pdf,
      consent: false,
    );

    expect(find.byKey(const Key('consent-agree')), findsOneWidget);
    // Close the consent sheet without agreeing.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(scanner.readPaths, isEmpty);
    expect(incoming.discarded, [_pdf]);
    expect(
      find.text('Turn on lab results to import a report.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('health-disclaimer')), findsOneWidget);
  });
}
