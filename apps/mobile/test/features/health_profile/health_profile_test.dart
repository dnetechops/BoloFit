import 'dart:convert';

import 'package:bolofit/features/health_profile/domain/health_profile.dart';
import 'package:bolofit/features/health_profile/domain/vitals.dart';
import 'package:bolofit/features/health_profile/presentation/health_profile_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

Map<String, dynamic> _consent(bool granted, [String purpose = 'lab_results']) =>
    {
      'purpose': purpose,
      'granted': granted,
      'granted_at': granted ? '2026-12-18T10:00:00+05:30' : null,
      'policy_version': granted ? '2026-12-18' : null,
      'current_version': '2026-12-18',
    };

Map<String, dynamic> _weight(int id, num kg, String day) => {
  'id': id,
  'kind': 'weight',
  'value': kg,
  'unit': 'kg',
  'measured_on': day,
  'source': 'manual',
};

Map<String, dynamic> _lab(
  int id,
  String marker,
  num value,
  String day, {
  String unit = 'ng/mL',
  String? flag = 'below',
}) => {
  'id': id,
  'marker': marker,
  'value': value,
  'unit': unit,
  'value_std': value,
  'standard_unit': unit,
  'ref_low': 30,
  'ref_high': 100,
  'flag': flag,
  'taken_on': day,
  'lab_name': 'City Lab',
  'note': null,
  'source': 'manual',
};

/// Lab and vitals consents share a path; the `purpose` query picks one.
void _consents(FakeApi api, {bool labs = false, bool vitals = false}) =>
    api.routes['GET /health-profile/consent'] = (o) => (
      200,
      {
        'data': o.queryParameters['purpose'] == 'vitals'
            ? _consent(vitals, 'vitals')
            : _consent(labs),
      },
    );

Map<String, dynamic> _vital(
  int id,
  String kind,
  num value,
  String at, {
  num? value2,
  String unit = 'mmHg',
}) => {
  'id': id,
  'kind': kind,
  'value': value,
  'value2': value2,
  'unit': unit,
  'measured_at': at,
  'source': 'healthkit',
};

Future<FakeApi> _open(
  WidgetTester tester, {
  bool consent = false,
  bool vitalsConsent = false,
  List<Map<String, dynamic>> weights = const [],
  List<Map<String, dynamic>> labs = const [],
  List<Map<String, dynamic>> vitals = const [],
}) async {
  final api = FakeApi()
    ..on('GET /me', 200, {'data': userJson()})
    ..on('GET /biomarkers', 200, {'data': _catalog})
    ..on('GET /body-measurements', 200, {'data': weights})
    ..on('GET /lab-results', 200, {'data': labs})
    ..on('GET /vitals', 200, {'data': vitals});
  _consents(api, labs: consent, vitals: vitalsConsent);
  await pumpApp(
    tester,
    api: api,
    storage: MemorySessionStorage(
      token: '1|abc',
      userJson: jsonEncode(userJson()),
    ),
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
  return api;
}

Future<void> _scrollTo(WidgetTester tester, Key key) =>
    tester.scrollUntilVisible(
      find.byKey(key),
      200,
      scrollable: find.byType(Scrollable).last,
    );

void main() {
  group('pure helpers', () {
    test('vitalStats: average, lowest, highest; diastolic separately', () {
      final rs = [
        VitalReading.fromJson(
          _vital(1, 'bp', 120, '2026-12-14T08:00:00Z', value2: 80),
        ),
        VitalReading.fromJson(
          _vital(2, 'bp', 130, '2026-12-15T08:00:00Z', value2: 90),
        ),
        VitalReading.fromJson(
          _vital(3, 'bp', 140, '2026-12-16T08:00:00Z', value2: 85),
        ),
      ];
      final s = vitalStats(rs)!;
      expect((s.avg, s.min, s.max), (130, 120, 140));
      final d = vitalStats(rs, second: true)!;
      expect((d.avg, d.min, d.max), (85, 80, 90));
      expect(vitalStats(const []), isNull);
      expect(vitalNumber('glucose', 104, GlucoseUnit.mmolL), '5.8');
      expect(vitalUnit('glucose', GlucoseUnit.mgDl), 'mg/dL');
    });

    test('weights, units and change', () {
      expect(WeightUnit.forCountry('US'), WeightUnit.lb);
      expect(WeightUnit.forCountry('IN'), WeightUnit.kg);
      expect(WeightUnit.forCountry('CA'), WeightUnit.kg);
      expect(formatWeight(68.04, WeightUnit.kg), '68 kg');
      expect(formatWeight(68.04, WeightUnit.lb), '150 lb');
      final h = [
        BodyMeasurement.fromJson(_weight(1, 70, '2026-10-01')),
        BodyMeasurement.fromJson(_weight(2, 68.8, '2026-12-18')),
      ];
      expect(weightChange(h, WeightUnit.kg), '−1.2 kg');
      expect(weightChange(h.sublist(1), WeightUnit.kg), isNull);
      expect(validateWeight('15', WeightUnit.kg), isNotNull);
      expect(validateWeight('150', WeightUnit.lb), isNull);
      expect(validateWeight('900', WeightUnit.lb), isNotNull);
    });

    test('lab helpers stay neutral and compare with the lab range only', () {
      final r = LabResult.fromJson(_lab(1, 'vitamin_d', 18.5, '2026-12-10'));
      expect(rangeLabel(r), '30–100 ng/mL');
      expect(flagLabel(r.flag), "Below your lab's range");
      expect(flagLabel(null), isNull);
      expect(fmtLab(5.50), '5.5');
      expect(longDate('2026-12-08'), '8 Dec 2026');

      final catalog = [for (final c in _catalog) Biomarker.fromJson(c)];
      final latest = latestPerMarker([
        LabResult.fromJson(_lab(3, 'vitamin_b12', 150, '2026-12-10')),
        LabResult.fromJson(_lab(2, 'vitamin_d', 25, '2026-12-01')),
        LabResult.fromJson(_lab(1, 'vitamin_d', 12, '2026-06-01')),
      ], catalog);
      expect([for (final l in latest) l.id], [2, 3]);

      expect(
        const LabInput(
          marker: 'vitamin_d',
          value: '18,5',
          unit: 'ng/mL',
          takenOn: '2026-12-10',
          refLow: '30',
          refHigh: '',
          labName: '  ',
          note: 'retest',
        ).toJson(),
        {
          'marker': 'vitamin_d',
          'value': 18.5,
          'unit': 'ng/mL',
          'taken_on': '2026-12-10',
          'ref_low': 30.0,
          'ref_high': null,
          'lab_name': null,
          'note': 'retest',
        },
      );
    });
  });

  testWidgets('empty profile: weight and lab results start off', (
    tester,
  ) async {
    final api = await _open(tester);

    expect(find.byKey(const Key('weight-empty')), findsOneWidget);
    expect(find.byKey(const Key('labs-enable')), findsOneWidget);
    expect(find.byKey(const Key('health-disclaimer')), findsOneWidget);
    expect(api.calls('GET /lab-results'), isEmpty, reason: 'no consent yet');
  });

  testWidgets('add a weight in the region unit, then the profile refreshes', (
    tester,
  ) async {
    final api = await _open(tester);
    api.on('POST /body-measurements', 201, {
      'data': _weight(5, 68.5, '2026-12-18'),
    });
    api.on('GET /body-measurements', 200, {
      'data': [_weight(4, 70, '2026-10-01'), _weight(5, 68.5, '2026-12-18')],
    });

    await tester.tap(find.byKey(const Key('weight-add')));
    await tester.pumpAndSettle();
    // The test phone's region is US, so the sheet opens in lb.
    expect(find.text('lb'), findsWidgets);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('weight-unit')),
        matching: find.text('kg'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weight-value')), '10');
    await tester.tap(find.byKey(const Key('health-save')));
    await tester.pumpAndSettle();
    expect(find.text('Between 20 and 400 kg'), findsOneWidget);
    expect(api.calls('POST /body-measurements'), isEmpty);

    await tester.enterText(find.byKey(const Key('weight-value')), '68.5');
    await tester.tap(find.byKey(const Key('health-save')));
    await tester.pumpAndSettle();

    final body = api.lastBody('POST /body-measurements') as Map;
    expect(body['kind'], 'weight');
    expect(body['value'], 68.5);
    expect(body['unit'], 'kg');
    expect(body['measured_on'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(find.byKey(const Key('weight-latest')), findsOneWidget);
    expect(find.text('68.5 kg'), findsWidgets);
    expect(find.textContaining('−1.5 kg since 1 Oct 2026'), findsOneWidget);
    expect(api.calls('GET /me').length, greaterThanOrEqualTo(2));
  });

  testWidgets('switching to lb shows the history in pounds', (tester) async {
    await _open(tester, weights: [_weight(4, 68.04, '2026-12-18')]);
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('weight-latest'))),
    );
    container.read(weightUnitProvider.notifier).set(WeightUnit.lb);
    await tester.pumpAndSettle();

    expect(find.text('150 lb'), findsWidgets);
  });

  testWidgets('delete a weight after confirming', (tester) async {
    final api = await _open(tester, weights: [_weight(4, 70, '2026-12-18')]);
    api.on('DELETE /body-measurements/4', 204);

    await tester.tap(find.byKey(const Key('weight-delete-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('weight-delete-confirm')));
    await tester.pumpAndSettle();

    expect(api.calls('DELETE /body-measurements/4'), hasLength(1));
  });

  testWidgets('lab results need both consent boxes', (tester) async {
    final api = await _open(tester);
    api.on('POST /health-profile/consent', 201, {'data': _consent(true)});

    await _scrollTo(tester, const Key('labs-enable'));
    await tester.tap(find.byKey(const Key('labs-enable')));
    await tester.pumpAndSettle();
    expect(find.textContaining('not sent to our AI provider'), findsOneWidget);

    Future<void> tapSave() async {
      await tester.tap(find.byKey(const Key('health-save')));
      await tester.pumpAndSettle();
    }

    await tapSave();
    await tester.tap(find.byKey(const Key('consent-agree')));
    await tester.pumpAndSettle();
    await tapSave();
    expect(api.calls('POST /health-profile/consent'), isEmpty);

    _consents(api, labs: true);
    await tester.tap(find.byKey(const Key('consent-adult')));
    await tester.pumpAndSettle();
    await tapSave();

    expect(api.lastBody('POST /health-profile/consent'), {
      'accept': true,
      'adult': true,
      'purpose': 'lab_results',
    });
    expect(find.byKey(const Key('labs-empty')), findsOneWidget);
    expect(find.byKey(const Key('lab-add')), findsOneWidget);
  });

  testWidgets('add a lab result with the lab range; server errors show', (
    tester,
  ) async {
    final api = await _open(tester, consent: true);
    api.on('POST /lab-results', 422, {
      'message': 'Invalid',
      'errors': {
        'unit': ['Use one of: ng/mL, nmol/L.'],
      },
    });

    await _scrollTo(tester, const Key('lab-add'));
    await tester.tap(find.byKey(const Key('lab-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lab-marker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vitamin D (25-OH)').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('lab-value')), '18.5');
    await tester.enterText(find.byKey(const Key('lab-low')), '30');
    await tester.enterText(find.byKey(const Key('lab-high')), '100');
    await tester.tap(find.byKey(const Key('health-save')));
    await tester.pumpAndSettle();

    expect(find.text('Use one of: ng/mL, nmol/L.'), findsOneWidget);

    api.on('POST /lab-results', 201, {
      'data': _lab(9, 'vitamin_d', 18.5, '2026-12-18'),
    });
    api.on('GET /lab-results', 200, {
      'data': [_lab(9, 'vitamin_d', 18.5, '2026-12-18')],
    });
    await tester.tap(find.byKey(const Key('health-save')));
    await tester.pumpAndSettle();

    final body = api.lastBody('POST /lab-results') as Map;
    expect(body['marker'], 'vitamin_d');
    expect(body['value'], 18.5);
    expect(body['unit'], 'ng/mL');
    expect(body['ref_low'], 30.0);
    expect(body['ref_high'], 100.0);
    expect(find.byKey(const Key('lab-vitamin_d')), findsOneWidget);
    expect(find.textContaining("Below your lab's range"), findsOneWidget);
  });

  testWidgets('a test opens its history; results can be deleted', (
    tester,
  ) async {
    final api = await _open(
      tester,
      consent: true,
      labs: [
        _lab(2, 'vitamin_d', 32, '2026-12-10', flag: 'within'),
        _lab(1, 'vitamin_d', 14, '2026-06-01'),
      ],
    );
    api.on('DELETE /lab-results/1', 204);

    await _scrollTo(tester, const Key('lab-vitamin_d'));
    await tester.tap(find.byKey(const Key('lab-vitamin_d')));
    await tester.pumpAndSettle();

    expect(find.text('Vitamin D (25-OH)'), findsOneWidget);
    expect(find.byKey(const Key('marker-latest')), findsOneWidget);
    expect(find.byKey(const Key('result-2')), findsOneWidget);
    expect(find.byKey(const Key('result-1')), findsOneWidget);
    expect(find.textContaining('lab range 30–100 ng/mL'), findsWidgets);

    await tester.tap(find.byKey(const Key('result-delete-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('result-delete-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls('DELETE /lab-results/1'), hasLength(1));
  });

  testWidgets('a test screen lists foods with its nutrient, as information', (
    tester,
  ) async {
    final api = await _open(
      tester,
      consent: true,
      labs: [_lab(2, 'vitamin_d', 14, '2026-12-10')],
    );
    api.on('GET /biomarkers/vitamin_d/foods', 200, {
      'data': {
        'marker': 'vitamin_d',
        'nutrient': {'key': 'vitamin_d', 'name': 'Vitamin D', 'unit': 'µg'},
        'source': 'USDA FoodData Central',
        'foods': [
          {
            'name': 'salmon',
            'per_serving': 11.14,
            'serving_unit': 'piece',
            'per_100g': 13.1,
          },
          {
            'name': 'fortified milk',
            'per_serving': 2.93,
            'serving_unit': 'glass',
            'per_100g': 1.2,
          },
          {
            'name': 'mushrooms',
            'per_serving': null,
            'serving_unit': null,
            'per_100g': 0.2,
          },
          {
            'name': 'egg curry',
            'per_serving': 1.98,
            'serving_unit': 'bowl',
            'per_100g': 0.99,
            'recipe': true,
          },
        ],
      },
    });

    await _scrollTo(tester, const Key('lab-vitamin_d'));
    await tester.tap(find.byKey(const Key('lab-vitamin_d')));
    await tester.pumpAndSettle();
    await _scrollTo(tester, const Key('marker-foods-note'));

    expect(find.text('Foods with vitamin D'), findsOneWidget);
    expect(find.text('Salmon'), findsOneWidget);
    expect(find.text('11.1 µg per piece'), findsOneWidget);
    expect(find.text('Fortified milk'), findsOneWidget);
    expect(find.text('0.2 µg per 100 g'), findsOneWidget);
    expect(find.text('Egg curry *'), findsOneWidget);
    expect(find.text('Salmon *'), findsNothing);
    expect(find.textContaining('typical home recipe'), findsOneWidget);
    expect(find.textContaining('not advice for your result'), findsOneWidget);
  });

  testWidgets('tests without a dietary nutrient show no food list', (
    tester,
  ) async {
    final api = await _open(
      tester,
      consent: true,
      labs: [_lab(3, 'vitamin_b12', 300, '2026-12-10', unit: 'pg/mL')],
    );
    api.on('GET /biomarkers/vitamin_b12/foods', 200, {
      'data': {
        'marker': 'vitamin_b12',
        'nutrient': null,
        'source': 'USDA FoodData Central',
        'foods': <Object>[],
      },
    });
    await _scrollTo(tester, const Key('lab-vitamin_b12'));
    await tester.tap(find.byKey(const Key('lab-vitamin_b12')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('marker-foods')), findsNothing);
    expect(api.calls('GET /biomarkers/vitamin_b12/foods'), hasLength(1));
  });

  testWidgets('turning lab results off erases them after a warning', (
    tester,
  ) async {
    final api = await _open(
      tester,
      consent: true,
      labs: [_lab(2, 'vitamin_d', 32, '2026-12-10')],
    );
    api.on('DELETE /health-profile/consent', 204);

    await tester.tap(find.byKey(const Key('health-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('labs-withdraw')));
    await tester.pumpAndSettle();
    expect(find.textContaining('erased now'), findsOneWidget);

    _consents(api);
    await tester.tap(find.byKey(const Key('labs-withdraw-confirm')));
    await tester.pumpAndSettle();

    expect(api.calls('DELETE /health-profile/consent'), hasLength(1));
    await _scrollTo(tester, const Key('labs-enable'));
    expect(find.byKey(const Key('labs-enable')), findsOneWidget);
  });

  testWidgets('vitals: own consent; turning on asks the OS for vitals only', (
    tester,
  ) async {
    final api = await _open(tester);
    api.on('POST /health-profile/consent', 201, {
      'data': _consent(true, 'vitals'),
    });

    await _scrollTo(tester, const Key('vitals-enable'));
    await tester.tap(find.byKey(const Key('vitals-enable')));
    await tester.pumpAndSettle();
    expect(find.text('Turn on vitals'), findsWidgets);
    expect(find.textContaining('raw values only'), findsOneWidget);

    _consents(api, vitals: true);
    await tester.tap(find.byKey(const Key('consent-agree')));
    await tester.tap(find.byKey(const Key('consent-adult')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('health-save')));
    await tester.pumpAndSettle();

    expect(api.lastBody('POST /health-profile/consent'), {
      'accept': true,
      'adult': true,
      'purpose': 'vitals',
    });
    await _scrollTo(tester, const Key('vitals-empty'));
    expect(find.byKey(const Key('vitals-empty')), findsOneWidget);
    // Lab results stay off: separate consent.
    await _scrollTo(tester, const Key('labs-enable'));
    expect(find.byKey(const Key('labs-enable')), findsOneWidget);
  });

  testWidgets('vitals show the latest of each kind, raw, with no flags', (
    tester,
  ) async {
    await _open(
      tester,
      vitalsConsent: true,
      vitals: [
        _vital(3, 'bp', 128, '2026-12-15T08:05:00+05:30', value2: 82),
        _vital(2, 'glucose', 104, '2026-12-15T07:30:00+05:30', unit: 'mg/dL'),
        _vital(1, 'bp', 135, '2026-12-14T08:00:00+05:30', value2: 88),
        _vital(4, 'spo2', 96.5, '2026-12-14T23:59:00+05:30', unit: '%'),
      ],
    );
    await _scrollTo(tester, const Key('vital-spo2'));

    expect(find.text('128/82 mmHg'), findsOneWidget);
    expect(find.text('135/88 mmHg'), findsNothing, reason: 'latest only');
    expect(find.text('104 mg/dL'), findsOneWidget);
    expect(find.text('96.5%'), findsOneWidget);
    expect(find.textContaining('daily average'), findsOneWidget);
    for (final word in ['high', 'low', 'normal']) {
      expect(find.textContaining(word), findsNothing, reason: word);
    }
  });

  testWidgets('turning vitals off erases them after a warning', (tester) async {
    final api = await _open(tester, vitalsConsent: true);
    api.on('DELETE /health-profile/consent', 204);

    await tester.tap(find.byKey(const Key('health-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('labs-withdraw')), findsNothing);
    await tester.tap(find.byKey(const Key('vitals-withdraw')));
    await tester.pumpAndSettle();

    _consents(api);
    await tester.tap(find.byKey(const Key('vitals-withdraw-confirm')));
    await tester.pumpAndSettle();

    expect(api.lastBody('DELETE /health-profile/consent'), {
      'purpose': 'vitals',
    });
    await _scrollTo(tester, const Key('vitals-enable'));
    expect(find.byKey(const Key('vitals-enable')), findsOneWidget);
  });

  testWidgets(
    'tapping a vital opens its history: chart, stats, period switch',
    (tester) async {
      final bp = [
        _vital(3, 'bp', 128, '2026-12-15T08:05:00+05:30', value2: 82),
        _vital(1, 'bp', 136, '2026-12-14T08:00:00+05:30', value2: 88),
        _vital(5, 'bp', 120, '2026-12-10T08:00:00+05:30', value2: 76),
      ];
      final api = await _open(
        tester,
        vitalsConsent: true,
        vitals: bp.take(1).toList(),
      );
      api.routes['GET /vitals'] = (o) => (
        200,
        {'data': o.queryParameters['kind'] == 'bp' ? bp : bp.take(1).toList()},
      );
      await _scrollTo(tester, const Key('vital-bp'));
      await tester.tap(find.byKey(const Key('vital-bp')));
      await tester.pumpAndSettle();

      expect(find.text('Blood pressure'), findsWidgets);
      expect(find.byKey(const Key('vital-latest')), findsOneWidget);
      expect(find.byKey(const Key('vital-chart')), findsOneWidget);
      expect(find.text('Average 128/82'), findsOneWidget);
      expect(find.text('Lowest 120/76'), findsOneWidget);
      expect(find.text('Highest 136/88'), findsOneWidget);
      expect(find.text('3 readings'), findsOneWidget);
      final q = api.calls('GET /vitals').last.queryParameters;
      expect((q['kind'], q['days']), ('bp', 90));
      for (final word in ['high ', 'low ', 'normal', 'elevated']) {
        expect(find.textContaining(word), findsNothing, reason: word);
      }

      await tester.tap(find.text('1 year'));
      await tester.pumpAndSettle();
      expect(api.calls('GET /vitals').last.queryParameters['days'], 365);
    },
  );

  testWidgets('a period with no readings says so', (tester) async {
    final api = await _open(
      tester,
      vitalsConsent: true,
      vitals: [
        _vital(2, 'glucose', 104, '2026-12-15T07:30:00+05:30', unit: 'mg/dL'),
      ],
    );
    api.routes['GET /vitals'] = (o) => (
      200,
      {
        'data': o.queryParameters['days'] == 30
            ? <Object>[]
            : [
                _vital(
                  2,
                  'glucose',
                  104,
                  '2026-12-15T07:30:00+05:30',
                  unit: 'mg/dL',
                ),
              ],
      },
    );
    await _scrollTo(tester, const Key('vital-glucose'));
    await tester.tap(find.byKey(const Key('vital-glucose')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('vital-chart')),
      findsNothing,
      reason: 'one point',
    );
    expect(find.text('1 reading'), findsOneWidget);

    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vital-history-empty')), findsOneWidget);
    expect(find.byKey(const Key('vital-disclaimer')), findsOneWidget);
  });
}
