import 'package:bolofit/features/dashboard/domain/dashboard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('parses the dashboard; reminder and sleep keep the user wall clock', () {
    final d = Dashboard.fromJson(
      dashboardJson(
        steps: 5400,
        sleep: {
          'hours': 6.75,
          'started_at': '2026-12-14T23:15:00+05:30',
          'ended_at': '2026-12-15T06:45:00+05:30',
          'source': 'healthkit',
        },
        nextReminder: {
          'schedule_id': 1,
          'type': 'meal',
          'label': 'Dinner',
          'at': '2026-12-15T20:30:00+05:30',
        },
      ),
    );
    expect(d.steps, 5400);
    expect(hhmm(d.sleep!.start!), '23:15');
    expect(hhmm(d.sleep!.end), '06:45');
    expect(d.nextReminder!.at, DateTime(2026, 12, 15, 20, 30));
    expect(d.nothingLogged, isTrue, reason: 'synced sleep is not a log');
  });

  test('an empty day with synced steps still nudges to log', () {
    expect(Dashboard.fromJson(dashboardJson(steps: 900)).nothingLogged, isTrue);
  });

  test('voice-logged sleep or water counts as logged', () {
    final night = {
      'hours': 7,
      'started_at': null,
      'ended_at': '2026-12-15T07:00:00+05:30',
      'source': 'manual',
    };
    expect(
      Dashboard.fromJson(dashboardJson(sleep: night)).nothingLogged,
      isFalse,
    );
    expect(
      Dashboard.fromJson(dashboardJson(waterMl: 250)).nothingLogged,
      isFalse,
    );
  });

  test('formatting helpers', () {
    expect(formatThousands(8123), '8,123');
    expect(formatThousands(999), '999');
    expect(formatThousands(1234567), '1,234,567');
    expect(formatHours(6.75), '6h 45m');
    expect(formatHours(8), '8h');
    expect(progress(12000, 8000), 1);
    expect(progress(4000, 8000), 0.5);
    expect(progress(10, 0), 0);
  });

  test('whenLabel and ago', () {
    final now = DateTime(2026, 12, 15, 10);
    expect(whenLabel(now, DateTime(2026, 12, 15, 20, 30)), '20:30');
    expect(whenLabel(now, DateTime(2026, 12, 16, 7)), 'Tomorrow 07:00');
    expect(whenLabel(now, DateTime(2026, 12, 18, 7)), 'Fri 07:00');
    expect(ago(now, now.subtract(const Duration(seconds: 20))), 'just now');
    expect(ago(now, now.subtract(const Duration(minutes: 5))), '5 min ago');
    expect(ago(now, now.subtract(const Duration(hours: 3))), '3 h ago');
  });
}
