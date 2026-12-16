import 'package:bolofit/features/health_profile/domain/health_profile.dart';
import 'package:bolofit/features/health_profile/domain/report_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// The API's catalog (GET /biomarkers), as the phone receives it.
const catalog = [
  Biomarker(
    key: 'vitamin_d',
    name: 'Vitamin D (25-OH)',
    group: 'vitamins',
    standardUnit: 'ng/mL',
    units: ['ng/mL', 'nmol/L'],
  ),
  Biomarker(
    key: 'vitamin_b12',
    name: 'Vitamin B12',
    group: 'vitamins',
    standardUnit: 'pg/mL',
    units: ['pg/mL', 'pmol/L'],
  ),
  Biomarker(
    key: 'folate',
    name: 'Folate (B9)',
    group: 'vitamins',
    standardUnit: 'ng/mL',
    units: ['ng/mL', 'nmol/L'],
  ),
  Biomarker(
    key: 'hemoglobin',
    name: 'Haemoglobin',
    group: 'blood',
    standardUnit: 'g/dL',
    units: ['g/dL', 'g/L'],
  ),
  Biomarker(
    key: 'ferritin',
    name: 'Ferritin',
    group: 'iron',
    standardUnit: 'ng/mL',
    units: ['ng/mL', 'µg/L'],
  ),
  Biomarker(
    key: 'iron',
    name: 'Serum iron',
    group: 'iron',
    standardUnit: 'µg/dL',
    units: ['µg/dL', 'µmol/L'],
  ),
  Biomarker(
    key: 'calcium',
    name: 'Calcium',
    group: 'minerals',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'mmol/L'],
  ),
  Biomarker(
    key: 'fasting_glucose',
    name: 'Fasting glucose',
    group: 'sugar',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'mmol/L'],
  ),
  Biomarker(
    key: 'hba1c',
    name: 'HbA1c',
    group: 'sugar',
    standardUnit: '%',
    units: ['%'],
  ),
  Biomarker(
    key: 'total_cholesterol',
    name: 'Total cholesterol',
    group: 'lipids',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'mmol/L'],
  ),
  Biomarker(
    key: 'ldl',
    name: 'LDL cholesterol',
    group: 'lipids',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'mmol/L'],
  ),
  Biomarker(
    key: 'hdl',
    name: 'HDL cholesterol',
    group: 'lipids',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'mmol/L'],
  ),
  Biomarker(
    key: 'triglycerides',
    name: 'Triglycerides',
    group: 'lipids',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'mmol/L'],
  ),
  Biomarker(
    key: 'tsh',
    name: 'TSH (thyroid)',
    group: 'thyroid',
    standardUnit: 'mIU/L',
    units: ['mIU/L', 'µIU/mL'],
  ),
  Biomarker(
    key: 'uric_acid',
    name: 'Uric acid',
    group: 'other',
    standardUnit: 'mg/dL',
    units: ['mg/dL', 'µmol/L'],
  ),
];

final today = DateTime(2026, 12, 15);

Map<String, (double, String?, double?, double?)> read(
  List<String> rows, {
  bool monthFirst = false,
}) => {
  for (final v in parseReport(
    rows,
    catalog,
    today: today,
    monthFirst: monthFirst,
  ).values)
    v.marker: (v.value, v.unit, v.refLow, v.refHigh),
};

void main() {
  test('an Indian lab report: names, values, units and the lab range', () {
    final got = read([
      'Patient Name : Mrs. Asha Rao        Age/Sex : 34 Y / F',
      'Sample Collected On : 12/12/2026 08:15 AM   Reported On : 13/12/2026',
      'Test Name   Result   Unit   Bio. Ref. Interval',
      'HAEMOGLOBIN (Hb)   11.2  L   g/dL   12.0 - 15.0',
      'Mean Corpuscular Hemoglobin (MCH)   26.1   pg   27 - 32',
      'Vitamin D, 25 - Hydroxy (CLIA)   18.4   ng/mL   30 - 100',
      'VITAMIN B12 (Cyanocobalamin)   245   pg/mL   211 - 911',
      'Ferritin   12.5   ng/mL   13 - 150',
      'Glucose, Fasting (F)   96   mg/dL   70 - 100',
      'Glucose PP   140   mg/dL   70 - 140',
      'HbA1c (Glycated Haemoglobin)   5.9   %   4.0 - 5.6',
      'TSH - Ultrasensitive   3,12   µIU/mL   0.35 - 5.50',
    ]);
    expect(got, {
      'vitamin_d': (18.4, 'ng/mL', 30.0, 100.0),
      'vitamin_b12': (245.0, 'pg/mL', 211.0, 911.0),
      'hemoglobin': (11.2, 'g/dL', 12.0, 15.0),
      'ferritin': (12.5, 'ng/mL', 13.0, 150.0),
      'fasting_glucose': (96.0, 'mg/dL', 70.0, 100.0),
      'hba1c': (5.9, '%', 4.0, 5.6),
      'tsh': (3.12, 'µIU/mL', 0.35, 5.5),
    });
  });

  test('a US/Canadian lipid panel: ratios and non-HDL are not mixed up', () {
    final got = read([
      'CHOLESTEROL, TOTAL   212 H   <200   mg/dL',
      'HDL CHOLESTEROL   48   > OR = 40   mg/dL',
      'TRIGLYCERIDES   1.9   mmol/L   < 1.7',
      'LDL-CHOLESTEROL   2.9   mmol/L   Optimal <2.6, Near 2.6-3.3',
      'CHOL/HDLC RATIO   4.4   <5.0',
      'NON HDL CHOLESTEROL   164   <130   mg/dL',
      'VLDL Cholesterol   30   mg/dL',
    ]);
    expect(got, {
      'total_cholesterol': (212.0, 'mg/dL', null, 200.0),
      'ldl': (2.9, 'mmol/L', null, null), // two ranges printed: left empty
      'hdl': (48.0, 'mg/dL', 40.0, null),
      'triglycerides': (1.9, 'mmol/L', null, 1.7),
    });
  });

  test('SI units, micro signs and spellings labs print', () {
    final got = read([
      '25-OH Vitamin D   45   nmol/L   75-250',
      'Iron   14.2   umol/L   9.0 - 30.4',
      'Total Iron Binding Capacity   60   umol/L',
      'Hemoglobin   128   g/L   120-160',
      'Serum Calcium   9.4   mg/dl   8.6 to 10.2',
      'Ionised calcium   1.2   mmol/L',
      'Folate (Serum)   7.1   ng/mL   > 5.38',
      'Uric Acid   6,8   mg/dL   2.6 - 6.0',
      'Vitamin B12   1,250   pg/mL',
    ]);
    expect(got['vitamin_d'], (45.0, 'nmol/L', 75.0, 250.0));
    expect(got['iron'], (14.2, 'µmol/L', 9.0, 30.4));
    expect(got['hemoglobin'], (128.0, 'g/L', 120.0, 160.0));
    expect(got['calcium'], (9.4, 'mg/dL', 8.6, 10.2));
    expect(got['folate'], (7.1, 'ng/mL', 5.38, null));
    expect(got['uric_acid'], (6.8, 'mg/dL', 2.6, 6.0));
    expect(got['vitamin_b12'], (1250.0, 'pg/mL', null, null));
  });

  test('no unit printed: left empty, never guessed', () {
    final got = read(['Vitamin D 32.0   30 - 100']);
    expect(got['vitamin_d'], (32.0, null, 30.0, 100.0));
  });

  test('headings, missing values and unrelated tests are skipped', () {
    expect(
      read([
        'IRON STUDIES',
        'Vitamin D',
        'LIPID PROFILE',
        'Urine Glucose   Nil',
        '1,25 Dihydroxy Vitamin D   40   pg/mL',
        'Platelet count   2.5   lakhs/cumm',
      ]),
      isEmpty,
    );
  });

  test('the first row for a test wins', () {
    final got = read(['Haemoglobin 12.1 g/dL', 'Hb 9.0 g/dL']);
    expect(got['hemoglobin']!.$1, 12.1);
  });

  group('rowsFromLines', () {
    test('rebuilds table rows from column blocks, left to right', () {
      final rows = rowsFromLines(const [
        // A results column read as its own block, out of order.
        OcrLine('18.4', 300, 102, 340, 120),
        OcrLine('245', 300, 142, 330, 160),
        OcrLine('Vitamin D', 10, 100, 120, 118),
        OcrLine('Vitamin B12', 10, 140, 130, 158),
        OcrLine('ng/mL', 400, 101, 450, 119),
        OcrLine('pg/mL', 400, 141, 450, 159),
      ]);
      expect(rows, ['Vitamin D  18.4  ng/mL', 'Vitamin B12  245  pg/mL']);
    });

    test('lines a full row apart stay separate', () {
      expect(
        rowsFromLines(const [
          OcrLine('a', 0, 0, 10, 20),
          OcrLine('b', 0, 21, 10, 41),
        ]),
        ['a', 'b'],
      );
    });
  });

  group('reportDate', () {
    String? date(List<String> rows, {bool us = false}) =>
        reportDate(rows, today: today, monthFirst: us);

    test('collection date first, day-first outside the US', () {
      expect(
        date(['Reported: 14/12/2026', 'Sample Collected: 03/12/2026 9:10']),
        '2026-12-03',
      );
      expect(date(['Collected: 12/03/2026']), '2026-03-12');
      expect(date(['Collected: 12/03/2026'], us: true), '2026-12-03');
      expect(date(['Collected: 12/25/2026'], us: false), isNull); // future
      expect(date(['Collected: 11/25/2026']), '2026-11-25');
    });

    test('month names, ISO dates, two-digit years', () {
      expect(date(['Collection Date: 09-Dec-2026']), '2026-12-09');
      expect(date(['Date Collected: Dec 9, 2026']), '2026-12-09');
      expect(date(['Specimen drawn 2026-11-30 07:45']), '2026-11-30');
      expect(date(['Collected : 05/11/26']), '2026-11-05');
    });

    test('no date, impossible dates and the future are ignored', () {
      expect(date(['Vitamin D 18 ng/mL']), isNull);
      expect(date(['Collected: 31/02/2026']), isNull);
      expect(date(['Report date: 16/12/2026']), isNull);
    });
  });
}
