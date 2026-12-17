import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/voice_log_draft.dart';
import 'entry_tiles.dart';
import 'log_controller.dart';
import '../../../app/brand_icons.g.dart';

/// Everything the parser understood, editable before saving.
class ConfirmationCard extends ConsumerWidget {
  const ConfirmationCard(this.draft, {super.key});

  final VoiceLogDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '“${draft.transcript}”',
          key: const Key('log-transcript'),
          style: theme.textTheme.bodyLarge?.copyWith(
            fontStyle: FontStyle.italic,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        for (final (i, q) in draft.unclear.indexed)
          Card(
            key: Key('unclear-$i'),
            color: scheme.tertiaryContainer,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Icon(
                Icons.help_outline,
                color: scheme.onTertiaryContainer,
              ),
              title: Text(
                q,
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
              subtitle: Text(
                'Fill it in below, or remove the entry.',
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
            ),
          ),
        for (final e in draft.entries)
          switch (e) {
            MealDraft() => MealTile(e, key: ValueKey('meal-${e.id}')),
            ExerciseDraft() => ExerciseTile(
              e,
              key: ValueKey('exercise-${e.id}'),
            ),
            WaterDraft() => WaterTile(e, key: ValueKey('water-${e.id}')),
            SleepDraft() => SleepTile(e, key: ValueKey('sleep-${e.id}')),
          },
        if (draft.scheduleChanges.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Reminders', style: theme.textTheme.titleMedium),
          for (final (i, c) in draft.scheduleChanges.indexed)
            SwitchListTile(
              key: Key('schedule-toggle-$i'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(BrandIcons.notification),
              title: Text(c.summary),
              value: c.enabled,
              onChanged: (v) => ref
                  .read(logControllerProvider.notifier)
                  .toggleScheduleChange(i, v),
            ),
        ],
        if (draft.entries.isEmpty && draft.scheduleChanges.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Nothing left to save. Discard and try again.'),
          ),
      ],
    );
  }
}
