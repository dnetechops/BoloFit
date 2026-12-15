import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/env.dart';
import 'api_health_controller.dart';

/// Today tab. Milestone 6 fills it with the dashboard; for now: greeting + API status.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final user = ref.watch(currentUserProvider);
    final health = ref.watch(apiHealthProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(env.appName)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(apiHealthProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Hi ${user?.name ?? ''} 👋',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text('Your day will show up here once you start logging.'),
            const SizedBox(height: 32),
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: health.when(
                  data: (h) =>
                      Text('API: ${h.status}', key: const Key('api-status')),
                  loading: () => const Text('API: checking…'),
                  error: (e, _) => Text(
                    'API error: ${e is ApiException ? e.message : e}',
                    key: const Key('api-status'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
                subtitle: Text(env.apiBaseUrl),
                trailing: IconButton(
                  tooltip: 'Retry',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => ref.invalidate(apiHealthProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
