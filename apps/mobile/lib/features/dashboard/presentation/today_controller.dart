import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/day_repository.dart';
import '../domain/day_summary.dart';

/// Today's confirmed entries. Invalidated after a log is confirmed.
final todayProvider = FutureProvider.autoDispose<DaySummary>(
  (ref) => ref.watch(dayRepositoryProvider).today(),
  retry: (_, _) => null,
);
