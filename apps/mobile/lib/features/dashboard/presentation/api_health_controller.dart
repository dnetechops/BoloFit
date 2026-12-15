import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/health_repository.dart';
import '../domain/api_health.dart';

/// Current API status. No auto-retry: the user taps "Retry".
final apiHealthProvider = FutureProvider.autoDispose<ApiHealth>(
  (ref) => ref.watch(healthRepositoryProvider).fetch(),
  retry: (_, _) => null,
);
