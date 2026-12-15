import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/env.dart';
import 'api_health_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(envProvider);
    final health = ref.watch(apiHealthProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(env.appName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              health.when(
                data: (h) => Text(
                  'API: ${h.status}',
                  key: const Key('api-status'),
                  style: theme.textTheme.headlineSmall,
                ),
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => Text(
                  'API error: ${e is ApiException ? e.message : e}',
                  key: const Key('api-status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(env.apiBaseUrl, style: theme.textTheme.bodySmall),
              const SizedBox(height: 24),
              FilledButton.tonal(
                onPressed: () => ref.invalidate(apiHealthProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
