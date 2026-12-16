/// Health profile models (`Biomarker`, `LabResult`, `BodyMeasurement`,
/// `HealthConsent` in openapi.yaml) and the pure helpers the screens use.
library;

class Biomarker {
  const Biomarker({
    required this.key,
    required this.name,
    required this.group,
    required this.standardUnit,
    required this.units,
  });

  factory Biomarker.fromJson(Map<String, dynamic> j) => Biomarker(
    key: j['key'] as String,
    name: j['name'] as String,
    group: j['group'] as String,
    standardUnit: j['standard_unit'] as String,
    units: [for (final u in j['units'] as List) u as String],
  );

  final String key;
  final String name;
  final String group;
  final String standardUnit;
  final List<String> units;
}

class HealthConsent {
  const HealthConsent({required this.granted, this.grantedAt});

  factory HealthConsent.fromJson(Map<String, dynamic> j) => HealthConsent(
    granted: j['granted'] as bool,
    grantedAt: j['granted_at'] == null
        ? null
        : DateTime.parse(j['granted_at'] as String),
  );

  final bool granted;
  final DateTime? grantedAt;
}

/// below | within | above the lab's own printed range; null without a range.
enum LabFlag { below, within, above }

class LabResult {
  const LabResult({
    required this.id,
    required this.marker,
    required this.value,
    required this.unit,
    required this.valueStd,
    required this.standardUnit,
    required this.takenOn,
    this.refLow,
    this.refHigh,
    this.flag,
    this.labName,
    this.note,
  });

  factory LabResult.fromJson(Map<String, dynamic> j) => LabResult(
    id: j['id'] as int,
    marker: j['marker'] as String,
    value: (j['value'] as num).toDouble(),
    unit: j['unit'] as String,
    valueStd: (j['value_std'] as num).toDouble(),
    standardUnit: j['standard_unit'] as String,
    takenOn: j['taken_on'] as String,
    refLow: (j['ref_low'] as num?)?.toDouble(),
    refHigh: (j['ref_high'] as num?)?.toDouble(),
    flag: switch (j['flag']) {
      'below' => LabFlag.below,
      'within' => LabFlag.within,
      'above' => LabFlag.above,
      _ => null,
    },
    labName: j['lab_name'] as String?,
    note: j['note'] as String?,
  );

  final int id;
  final String marker;
  final double value;
  final String unit;
  final double valueStd;
  final String standardUnit;

  /// YYYY-MM-DD.
  final String takenOn;
  final double? refLow;
  final double? refHigh;
  final LabFlag? flag;
  final String? labName;
  final String? note;
}

class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.kind,
    required this.valueMetric,
    required this.measuredOn,
    this.source = 'manual',
  });

  factory BodyMeasurement.fromJson(Map<String, dynamic> j) => BodyMeasurement(
    id: j['id'] as int,
    kind: j['kind'] as String,
    valueMetric: (j['value'] as num).toDouble(),
    measuredOn: j['measured_on'] as String,
    source: j['source'] as String? ?? 'manual',
  );

  final int id;

  /// weight | waist | body_fat
  final String kind;

  /// kg, cm or % (body fat).
  final double valueMetric;

  /// YYYY-MM-DD.
  final String measuredOn;

  /// manual, or healthkit / health_connect for a smart scale's reading.
  final String source;

  /// "Apple Health" / "Health Connect", or null when typed in the app.
  String? get syncedFrom => switch (source) {
    'healthkit' => 'Apple Health',
    'health_connect' => 'Health Connect',
    _ => null,
  };
}

/// kg | lb. Default from the phone's region: lb in the US, kg elsewhere.
enum WeightUnit {
  kg,
  lb;

  static WeightUnit forCountry(String? countryCode) =>
      countryCode == 'US' ? WeightUnit.lb : WeightUnit.kg;

  double fromKg(double kg) => this == WeightUnit.kg ? kg : kg / 0.45359237;
}

/// 68.0 -> "68", 68.45 -> "68.5" (one decimal at most).
String fmt1(double v) {
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? r.toInt().toString() : r.toStringAsFixed(1);
}

/// Up to 2 decimals, trailing zeros dropped: 5.50 -> "5.5", 18 -> "18".
String fmtLab(double v) {
  var s = v.toStringAsFixed(2);
  s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  return s;
}

/// "68.5 kg" or "151 lb".
String formatWeight(double kg, WeightUnit unit) =>
    '${fmt1(unit.fromKg(kg))} ${unit.name}';

/// "−1.2 kg" / "+0.5 kg" / "No change" between the first and last weight.
String? weightChange(List<BodyMeasurement> history, WeightUnit unit) {
  if (history.length < 2) return null;
  final d =
      unit.fromKg(history.last.valueMetric) -
      unit.fromKg(history.first.valueMetric);
  if (d.abs() < 0.05) return 'No change';
  return '${d < 0 ? '−' : '+'}${fmt1(d.abs())} ${unit.name}';
}

/// "18–100 ng/mL", "under 200 mg/dL", "over 40 mg/dL", or null.
String? rangeLabel(LabResult r) {
  final lo = r.refLow;
  final hi = r.refHigh;
  if (lo != null && hi != null) return '${fmtLab(lo)}–${fmtLab(hi)} ${r.unit}';
  if (hi != null) return 'under ${fmtLab(hi)} ${r.unit}';
  if (lo != null) return 'over ${fmtLab(lo)} ${r.unit}';
  return null;
}

/// Wording is deliberately neutral: it compares with the lab's range, it doesn't diagnose.
String? flagLabel(LabFlag? f) => switch (f) {
  LabFlag.below => "Below your lab's range",
  LabFlag.within => "Within your lab's range",
  LabFlag.above => "Above your lab's range",
  null => null,
};

/// The newest result for each marker, in catalog order.
List<LabResult> latestPerMarker(
  List<LabResult> newestFirst,
  List<Biomarker> catalog,
) {
  final seen = <String, LabResult>{};
  for (final r in newestFirst) {
    seen.putIfAbsent(r.marker, () => r);
  }
  return [
    for (final b in catalog)
      if (seen[b.key] != null) seen[b.key]!,
  ];
}

/// Display name for a marker key ("vitamin_d" -> "Vitamin D (25-OH)").
String markerName(String key, List<Biomarker> catalog) {
  for (final b in catalog) {
    if (b.key == key) return b.name;
  }
  return key;
}

double? _num(String? v) =>
    double.tryParse((v ?? '').trim().replaceAll(',', '.'));

/// Same limits as the API: 20–400 kg (44–880 lb).
String? validateWeight(String? v, WeightUnit unit) {
  final n = _num(v);
  final (lo, hi) = unit == WeightUnit.kg ? (20.0, 400.0) : (44.0, 880.0);
  if (n == null) return 'Enter a number';
  return n < lo || n > hi
      ? 'Between ${fmt1(lo)} and ${fmt1(hi)} ${unit.name}'
      : null;
}

String? validateLabValue(String? v) {
  final n = _num(v);
  if (n == null) return 'Enter the value from your report';
  if (n <= 0 || n > 100000) return 'Check the value';
  return null;
}

/// Optional range bound.
String? validateRangeBound(String? v) {
  if ((v ?? '').trim().isEmpty) return null;
  final n = _num(v);
  return n == null || n < 0 ? 'Enter a number' : null;
}

/// DateTime -> "2026-12-18" (local calendar date).
String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "2026-12-18" -> "18 Dec 2026".
String longDate(String ymd) {
  final p = ymd.split('-');
  return '${int.parse(p[2])} ${_months[int.parse(p[1]) - 1]} ${p[0]}';
}

/// "2026-12-18" -> DateTime (local midnight).
DateTime parseYmd(String ymd) {
  final p = ymd.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}
