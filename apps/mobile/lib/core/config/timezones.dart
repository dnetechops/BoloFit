import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// All IANA zone names incl. legacy aliases and UTC (the API maps aliases to canonical).
final timezoneNamesProvider = Provider<List<String>>((ref) {
  tzdata.initializeTimeZones();
  return tz.timeZoneDatabase.locations.keys.toList()..sort();
});
