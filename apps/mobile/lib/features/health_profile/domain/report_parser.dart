/// Report scanning, the pure part: OCR lines in, lab values out.
///
/// Runs on the phone after on-device OCR. It only *reads* what the report
/// prints (value, unit, the lab's own range, date). It never judges a value.
/// Every value it finds is shown to the user to check before anything is
/// saved. When in doubt it leaves a field empty rather than guess.
library;

import 'dart:math' as math;

import 'health_profile.dart';

/// One line of text as OCR found it, with its box in image pixels.
class OcrLine {
  const OcrLine(this.text, this.left, this.top, this.right, this.bottom);

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get centerY => (top + bottom) / 2;
  double get height => math.max(1, bottom - top);
}

/// A lab value read from the report, for the user to check.
class ScannedValue {
  const ScannedValue({
    required this.marker,
    required this.value,
    required this.row,
    this.unit,
    this.refLow,
    this.refHigh,
  });

  /// A [Biomarker.key].
  final String marker;
  final double value;

  /// One of the marker's units; null when the report's unit wasn't found.
  final String? unit;
  final double? refLow;
  final double? refHigh;

  /// The report row it came from, shown so the user can compare.
  final String row;
}

class ReportScan {
  const ReportScan({required this.values, this.takenOn, this.rowCount = 0});

  final List<ScannedValue> values;

  /// YYYY-MM-DD from the report (collection date preferred), if found.
  final String? takenOn;

  /// How many rows of text OCR found (0 = the photo had no readable text).
  final int rowCount;
}

/// Lines -> table rows, each read left to right.
///
/// OCR reads a table's columns as separate blocks, so a test's name, result
/// and range come back far apart. Lines whose vertical centres sit within
/// half a line height of a row are put back on that row.
List<String> rowsFromLines(List<OcrLine> lines) {
  final sorted = [...lines.where((l) => l.text.trim().isNotEmpty)]
    ..sort((a, b) => a.centerY.compareTo(b.centerY));
  final rows = <List<OcrLine>>[];
  for (final l in sorted) {
    if (rows.isNotEmpty) {
      final row = rows.last;
      final centre =
          row.map((r) => r.centerY).reduce((a, b) => a + b) / row.length;
      final h = math.min(
        l.height,
        row.map((r) => r.height).reduce((a, b) => a + b) / row.length,
      );
      if ((l.centerY - centre).abs() <= h / 2) {
        row.add(l);
        continue;
      }
    }
    rows.add([l]);
  }
  return [
    for (final r in rows)
      (r..sort((a, b) => a.left.compareTo(b.left)))
          .map((l) => l.text.trim())
          .join('  '),
  ];
}

/// Reads every tracked test from the report's rows. First match per test wins.
ReportScan parseReport(
  List<String> rows,
  List<Biomarker> catalog, {
  required DateTime today,
  bool monthFirst = false,
}) {
  final known = {for (final b in catalog) b.key: b};
  final found = <String, ScannedValue>{};
  for (final row in rows) {
    final hit = _matchMarker(row);
    if (hit == null) continue;
    final b = known[hit.key];
    if (b == null || found.containsKey(b.key)) continue;
    final v = _readValues(row, hit.end, b);
    if (v != null) found[b.key] = v;
  }
  return ReportScan(
    values: [for (final b in catalog) ?found[b.key]],
    takenOn: reportDate(rows, today: today, monthFirst: monthFirst),
    rowCount: rows.length,
  );
}

// Test names -----------------------------------------------------------------

typedef _Alias = ({String key, RegExp match, RegExp? not});

RegExp _r(String s) => RegExp(s, caseSensitive: false);

/// Order matters: HbA1c before haemoglobin, specific before general.
final List<_Alias> _aliases = [
  (
    key: 'hba1c',
    match: _r(r'h\s*b\s*a\s*1\s*c|\ba1c\b|glycated|glycosylated'),
    not: null,
  ),
  (
    key: 'fasting_glucose',
    match: _r(
      r'(fasting|\bfbs\b|\bfpg\b)[^0-9]*?(glucose|sugar)|glucose[^0-9]*?fasting|\bfbs\b|\bfpg\b',
    ),
    not: _r(r'post\s*prandial|\bpp\b|random|\brbs\b|urine'),
  ),
  (
    key: 'vitamin_d',
    match: _r(
      r'(25\s*-?\s*\(?\s*oh\s*\)?\s*|25\s*-?\s*hydroxy\s*)?vitamin\s*-?\s*d\s*[23]?\b',
    ),
    not: _r(r'dihydroxy|1\s*,\s*25'),
  ),
  (
    key: 'vitamin_b12',
    match: _r(
      r'vitamin\s*-?\s*b\s*-?\s*12|cyanocobalamin|cobalamin|\bb\s*12\b',
    ),
    not: null,
  ),
  (key: 'folate', match: _r(r'folate|folic\s*acid|vitamin\s*b\s*9'), not: null),
  (key: 'ferritin', match: _r(r'ferritin'), not: null),
  (
    key: 'iron',
    match: _r(r'\biron\b'),
    not: _r(r'binding|tibc|uibc|saturation|studies|profile'),
  ),
  (
    key: 'hemoglobin',
    match: _r(r'ha?emoglobin|\bhgb\b|\bhb\b'),
    not: _r(r'corpuscular|\bmch|a1c|glyc|electrophoresis|urine'),
  ),
  (key: 'calcium', match: _r(r'calcium'), not: _r(r'ioni[sz]ed|urine')),
  (
    key: 'ldl',
    match: _r(r'\bldl\b|low\s*density'),
    not: _r(r'ratio|/\s*hdl|hdl\s*/'),
  ),
  (
    key: 'hdl',
    match: _r(r'\bhdl\b|high\s*density'),
    not: _r(r'ratio|non\s*-?\s*hdl|/\s*hdl|hdl\s*/'),
  ),
  (
    key: 'total_cholesterol',
    match: _r(r'cholesterol'),
    not: _r(r'\bhdl|\bldl|vldl|non\s*-?\s*hdl|ratio|density'),
  ),
  (key: 'triglycerides', match: _r(r'triglycerides?'), not: null),
  (
    key: 'tsh',
    match: _r(r'\btsh\b|thyroid\s*stimulating'),
    not: _r(r'receptor|antibod'),
  ),
  (key: 'uric_acid', match: _r(r'uric\s*acid|\burate\b'), not: _r(r'urine')),
];

({String key, int end})? _matchMarker(String row) {
  for (final a in _aliases) {
    final m = a.match.firstMatch(row);
    if (m == null) continue;
    if (a.not?.hasMatch(row) ?? false) continue;
    return (key: a.key, end: m.end);
  }
  return null;
}

// Value, unit, range ---------------------------------------------------------

const _num = r'\d{1,6}(?:[.,]\d+)?';
final _range = _r('($_num)\\s*(?:-|–|—|to)\\s*($_num)');
final _upper = _r(
  '(?:<|≤|upto|up\\s*to|less\\s*than|below)\\s*(?:or\\s*)?=?\\s*($_num)',
);
final _lower = _r(
  '(?:>|≥|more\\s*than|greater\\s*than|above)\\s*(?:or\\s*)?=?\\s*($_num)',
);
final _number = RegExp('(?<![\\d.,])$_num(?![\\d])');

/// Words and codes that sit between a test name and its result.
final _noise = [
  // "(CLIA)", "(25-OH)", "(Serum)"; keeps "(30 - 100)".
  _r(r'\((?=[^)]*[a-z])[^)]*\)'),
  _r(r'(?<![\d.,])\d+\s*-?\s*\(?\s*oh\b\)?'),
  _r(r'(?<![\d.,])\d+\s*-\s*(?=[a-z]{3})'),
  _r(r'\b[a-z]+\d+[a-z0-9]*\b'),
];

ScannedValue? _readValues(String row, int nameEnd, Biomarker b) {
  var text = row.substring(nameEnd);
  for (final n in _noise) {
    text = text.replaceAll(n, ' ');
  }

  // The lab's range: only when the row prints exactly one, else leave empty
  // (lipid rows often list several cut-offs).
  final ranges = <(double?, double?)>[];
  for (final m in _range.allMatches(text)) {
    final lo = parseReportNumber(m[1]!);
    final hi = parseReportNumber(m[2]!);
    if (lo != null && hi != null && lo < hi) ranges.add((lo, hi));
  }
  text = text.replaceAll(_range, ' ');
  for (final m in _upper.allMatches(text)) {
    ranges.add((null, parseReportNumber(m[1]!)));
  }
  text = text.replaceAll(_upper, ' ');
  for (final m in _lower.allMatches(text)) {
    ranges.add((parseReportNumber(m[1]!), null));
  }
  text = text.replaceAll(_lower, ' ');

  final first = _number.firstMatch(text);
  final value = first == null ? null : parseReportNumber(first[0]!);
  if (value == null || value <= 0 || value > 100000) return null;

  final range = ranges.length == 1 ? ranges.single : (null, null);
  return ScannedValue(
    marker: b.key,
    value: value,
    unit: findUnit(text.substring(first!.end), b) ?? findUnit(text, b),
    refLow: range.$1,
    refHigh: range.$2,
    row: row,
  );
}

/// "18.4" -> 18.4, "18,4" -> 18.4, "1,250" -> 1250.
double? parseReportNumber(String s) {
  final t = RegExp(r'^\d{1,3},\d{3}$').hasMatch(s)
      ? s.replaceAll(',', '')
      : s.replaceAll(',', '.');
  return double.tryParse(t);
}

/// Spellings labs print for the catalog's units.
const _unitAliases = <String, List<String>>{
  'g/dL': ['g%', 'gm%', 'gms%', 'g/dl', 'gm/dl', 'gms/dl'],
  'µg/dL': ['mcg/dl'],
  'µIU/mL': ['uiu/ml', 'microiu/ml', 'mclu/ml', 'uiu/mi'],
  'µg/L': ['mcg/l'],
  'µmol/L': ['umol/l'],
};

String _normUnit(String u) => u
    .toLowerCase()
    .replaceAll(RegExp('[µμ]'), 'u')
    .replaceAll('mcg', 'ug')
    .replaceAll(RegExp(r'\bgms?\b'), 'g')
    .replaceAll(RegExp(r'\s*/\s*'), '/')
    .replaceAll(RegExp(r'\s+%'), '%')
    .replaceAll('ltr', 'l');

/// The marker's unit as printed in [text], or null. Never guessed from the
/// value: a wrong unit (nmol/L vs ng/mL) would mislead more than a blank.
String? findUnit(String text, Biomarker b) {
  final hay = _normUnit(text);
  String? best;
  var at = 1 << 30;
  for (final u in b.units) {
    for (final spelling in {u, ...?_unitAliases[u]}) {
      final m = RegExp(
        '(?<![a-z])${RegExp.escape(_normUnit(spelling))}(?![a-z])',
      ).firstMatch(hay);
      if (m != null && m.start < at) {
        at = m.start;
        best = u;
      }
    }
  }
  return best;
}

// Date -----------------------------------------------------------------------

const _monthNames = [
  'jan',
  'feb',
  'mar',
  'apr',
  'may',
  'jun',
  'jul',
  'aug',
  'sep',
  'oct',
  'nov',
  'dec',
];

/// The test date printed on the report (collection first), as YYYY-MM-DD.
/// [monthFirst] reads 03/04/2026 as 4 March (US); otherwise 3 April.
String? reportDate(
  List<String> rows, {
  required DateTime today,
  bool monthFirst = false,
}) {
  final tiers = [
    _r(r'collect|sample|drawn|specimen'),
    _r(r'receiv|regist|booked'),
    _r(r'report|date'),
  ];
  for (final tier in tiers) {
    for (final row in rows) {
      final m = tier.firstMatch(row);
      if (m == null) continue;
      // Read from the label on, so "Collected: 12/11/26  Reported: 13/11/26"
      // picks the collection date.
      final d = _firstDate(row.substring(m.start), monthFirst);
      if (d != null && !d.isAfter(today) && d.year >= 1990) return ymd(d);
    }
  }
  return null;
}

DateTime? _firstDate(String s, bool monthFirst) {
  final candidates = <(int, DateTime?)>[];

  for (final m in RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b').allMatches(s)) {
    candidates.add((m.start, _date(m[1]!, m[2]!, m[3]!)));
  }
  for (final m in RegExp(
    r'\b(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2,4})\b',
  ).allMatches(s)) {
    var (a, b) = (int.parse(m[1]!), int.parse(m[2]!));
    // A part over 12 can only be the day.
    final dayFirst = a > 12 || (b <= 12 && !monthFirst);
    if (!dayFirst) (a, b) = (b, a);
    candidates.add((m.start, _date(m[3]!, '$b', '$a')));
  }
  for (final m in _r(
    r'\b(\d{1,2})(?:st|nd|rd|th)?[\s\-/.]*([a-z]{3})[a-z]*[\s\-/.,]*(\d{2,4})\b',
  ).allMatches(s)) {
    final mon = _monthNames.indexOf(m[2]!.toLowerCase()) + 1;
    if (mon > 0) candidates.add((m.start, _date(m[3]!, '$mon', m[1]!)));
  }
  for (final m in _r(
    r'\b([a-z]{3})[a-z]*[\s.]+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})\b',
  ).allMatches(s)) {
    final mon = _monthNames.indexOf(m[1]!.toLowerCase()) + 1;
    if (mon > 0) candidates.add((m.start, _date(m[3]!, '$mon', m[2]!)));
  }

  candidates.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (_, d) in candidates) {
    if (d != null) return d;
  }
  return null;
}

DateTime? _date(String y, String m, String d) {
  var year = int.parse(y);
  if (year < 100) year += 2000;
  final month = int.parse(m);
  final day = int.parse(d);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final dt = DateTime(year, month, day);
  // Rejects 31 Feb and friends (DateTime rolls them over).
  return dt.month == month ? dt : null;
}
