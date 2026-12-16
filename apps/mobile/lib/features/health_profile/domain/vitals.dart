/// Vitals from Apple Health / Health Connect (`VitalReading` in openapi.yaml).
/// Raw values only: no ranges, flags or advice (not a medical device).
library;

import 'health_profile.dart' show fmt1, longDate;

/// Display order and names.
const vitalKinds = <String, String>{
  'bp': 'Blood pressure',
  'glucose': 'Blood glucose',
  'spo2': 'Blood oxygen',
  'resp_rate': 'Respiratory rate',
  'body_temp': 'Body temperature',
};

class VitalReading {
  const VitalReading({
    required this.id,
    required this.kind,
    required this.value,
    required this.unit,
    required this.measuredAt,
    this.value2,
  });

  factory VitalReading.fromJson(Map<String, dynamic> j) => VitalReading(
    id: j['id'] as int,
    kind: j['kind'] as String,
    value: (j['value'] as num).toDouble(),
    value2: (j['value2'] as num?)?.toDouble(),
    unit: j['unit'] as String,
    measuredAt: DateTime.parse(j['measured_at'] as String),
  );

  final int id;
  final String kind;
  final double value;

  /// Diastolic (bp only).
  final double? value2;
  final String unit;

  /// As the API sent it (user's timezone offset); shown as local wall time.
  final DateTime measuredAt;
}

/// mg/dL in India and the US; mmol/L where labs report it that way.
enum GlucoseUnit {
  mgDl,
  mmolL;

  static const _mmolCountries = {'CA', 'GB', 'AU', 'NZ', 'IE', 'ZA'};

  static GlucoseUnit forCountry(String? countryCode) =>
      _mmolCountries.contains(countryCode) ? mmolL : mgDl;
}

/// "128/82 mmHg", "104 mg/dL" (or "5.8 mmol/L"), "97%", "14 breaths/min", "36.7 °C".
String formatVital(VitalReading r, GlucoseUnit glucose) => switch (r.kind) {
  'bp' => '${r.value.round()}/${r.value2?.round() ?? '–'} mmHg',
  'glucose' when glucose == GlucoseUnit.mmolL =>
    '${(r.value / 18.016).toStringAsFixed(1)} mmol/L',
  'glucose' => '${r.value.round()} mg/dL',
  'spo2' => '${fmt1(r.value)}%',
  'resp_rate' => '${fmt1(r.value)} breaths/min',
  'body_temp' => '${r.value.toStringAsFixed(1)} °C',
  _ => '${fmt1(r.value)} ${r.unit}',
};

/// The newest reading of each kind, in display order. [readings] is newest first.
List<VitalReading> latestByKind(List<VitalReading> readings) => [
  for (final kind in vitalKinds.keys)
    ?readings.where((r) => r.kind == kind).firstOrNull,
];

/// SpO2 and breathing rate are daily averages: show the day. Spot readings
/// (BP, glucose, temperature) also show the time.
String vitalWhen(VitalReading r) {
  final l = r.measuredAt.toLocal();
  final day = longDate(
    '${l.year.toString().padLeft(4, '0')}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}',
  );
  if (r.kind == 'spo2' || r.kind == 'resp_rate') return '$day · daily average';
  return '$day, ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

/// Average, lowest and highest over a period: plain arithmetic on what was
/// recorded, never compared with any range.
typedef VitalStats = ({double avg, double min, double max});

/// [second]: blood pressure's diastolic instead of the main value.
VitalStats? vitalStats(List<VitalReading> readings, {bool second = false}) {
  final v = [for (final r in readings) ?(second ? r.value2 : r.value)];
  if (v.isEmpty) return null;
  return (
    avg: v.reduce((a, b) => a + b) / v.length,
    min: v.reduce((a, b) => a < b ? a : b),
    max: v.reduce((a, b) => a > b ? a : b),
  );
}

/// A number in the kind's own unit and precision, without the unit.
String vitalNumber(String kind, double v, GlucoseUnit glucose) =>
    switch (kind) {
      'bp' => '${v.round()}',
      'glucose' when glucose == GlucoseUnit.mmolL =>
        (v / 18.016).toStringAsFixed(1),
      'glucose' => '${v.round()}',
      'body_temp' => v.toStringAsFixed(1),
      _ => fmt1(v),
    };

/// The unit as shown (glucose follows the region).
String vitalUnit(String kind, GlucoseUnit glucose) => switch (kind) {
  'bp' => 'mmHg',
  'glucose' => glucose == GlucoseUnit.mmolL ? 'mmol/L' : 'mg/dL',
  'spo2' => '%',
  'resp_rate' => 'breaths/min',
  'body_temp' => '°C',
  _ => '',
};

/// The periods the history screen offers, in days.
const vitalPeriods = [30, 90, 365];
