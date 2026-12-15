import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dashboard/domain/day_summary.dart';
import '../data/history_repository.dart';
import '../domain/week.dart';

/// One week by any date in it ("today" for the current one). Invalidated with
/// todayProvider after every log, edit and health sync.
final weekProvider = FutureProvider.autoDispose.family<Week, String>(
  (ref, date) => ref.watch(historyRepositoryProvider).week(date),
  retry: (_, _) => null,
);

/// Every entry of one past day, for the day detail screen.
final historyDayProvider = FutureProvider.autoDispose
    .family<DaySummary, String>(
      (ref, date) => ref.watch(historyRepositoryProvider).day(date),
      retry: (_, _) => null,
    );

/// Call wherever todayProvider is invalidated, so history never shows stale totals.
void invalidateHistory(Ref ref) {
  ref.invalidate(weekProvider);
  ref.invalidate(historyDayProvider);
}
