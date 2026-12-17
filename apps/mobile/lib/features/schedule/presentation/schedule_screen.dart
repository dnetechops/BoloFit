import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../domain/reminder_plan.dart';
import '../domain/schedule.dart';
import 'schedule_controller.dart';
import 'schedule_editor.dart';
import '../../../app/brand_icons.g.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(scheduleControllerProvider);
    final list = schedules.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      floatingActionButton: list == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('schedule-add'),
              onPressed: () => showScheduleEditor(context),
              icon: const Icon(BrandIcons.notification),
              label: const Text('Add reminder'),
            ),
      body: switch (schedules) {
        AsyncData(value: final list) => RefreshIndicator(
          onRefresh: () => ref.refresh(scheduleControllerProvider.future),
          child: _ScheduleList(list),
        ),
        AsyncError(:final error) => _LoadError(
          message: error is ApiException
              ? error.message
              : 'Could not load reminders.',
          onRetry: () => ref.invalidate(scheduleControllerProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ScheduleList extends ConsumerWidget {
  const _ScheduleList(this.list);

  final List<Schedule> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (list.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: const [
          SizedBox(height: 48),
          Icon(BrandIcons.notification, size: 56),
          SizedBox(height: 16),
          Text(
            'No reminders yet',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 8),
          Text(
            'Add meal, gym, water or bedtime reminders. '
            'Or just say "remind me to drink water at 11" on the Log tab.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final allowed = ref.watch(notificationsAllowedProvider).value ?? true;
    final needsPermission = !allowed && list.any((s) => s.canRemind);
    final dropped = planReminders(list).dropped;

    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (needsPermission) const _NotificationsOffBanner(),
        if (dropped > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Your phone allows $maxPendingReminders reminders per app. '
              '$dropped are not scheduled. Turn some off or use "Every day".',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            "Smart reminders: if you've already logged it today, that "
            "day's reminder stays quiet.",
            key: Key('smart-reminders-note'),
          ),
        ),
        for (final s in list) _ScheduleTile(s),
      ],
    );
  }
}

class _ScheduleTile extends ConsumerWidget {
  const _ScheduleTile(this.schedule);

  final Schedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = schedule;
    final muted = !s.active;
    final skipped = ref.watch(skippedTodayProvider)[s.id];
    return ListTile(
      key: Key('schedule-${s.id}'),
      leading: Icon(typeIcon(s.type)),
      title: Text(s.label),
      subtitle: skipped == null
          ? Text(s.summary)
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${s.summary}\n'),
                  TextSpan(
                    text: '✓ Skipped today: $skipped',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              key: Key('schedule-skipped-${s.id}'),
            ),
      enabled: true,
      textColor: muted ? Theme.of(context).disabledColor : null,
      iconColor: muted ? Theme.of(context).disabledColor : null,
      onTap: () => showScheduleEditor(context, existing: s),
      trailing: Switch(
        key: Key('schedule-switch-${s.id}'),
        value: s.active,
        onChanged: (v) async {
          try {
            await ref
                .read(scheduleControllerProvider.notifier)
                .setActive(s.id, v);
          } on ApiException catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(e.message)));
            }
          }
        },
      ),
    );
  }
}

class _NotificationsOffBanner extends ConsumerWidget {
  const _NotificationsOffBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const Key('notifications-off'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications are off, so reminders will not show.',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  final ok = await ref
                      .read(scheduleControllerProvider.notifier)
                      .enableNotifications();
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Allow notifications for this app in your phone's Settings.",
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Turn on'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

IconData typeIcon(String type) => switch (type) {
  'meal' => BrandIcons.nutrition,
  'gym' => Icons.fitness_center,
  'exercise' => BrandIcons.activity,
  'water' => BrandIcons.water,
  'sleep' => BrandIcons.sleep,
  _ => BrandIcons.notification,
};
