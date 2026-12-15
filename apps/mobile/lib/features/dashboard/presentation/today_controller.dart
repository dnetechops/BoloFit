import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';
import '../domain/dashboard.dart';

/// The Today screen (GET /dashboard/today). Invalidated after a log is
/// confirmed and after every health sync.
final todayProvider = FutureProvider.autoDispose<Dashboard>(
  (ref) => ref.watch(dashboardRepositoryProvider).today(),
  retry: (_, _) => null,
);
