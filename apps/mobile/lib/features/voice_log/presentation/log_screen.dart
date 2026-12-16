import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/form_error_banner.dart';
import 'confirmation_card.dart';
import '../data/voice_log_repository.dart';
import 'log_controller.dart';
import 'voice_button.dart';

/// Log tab: speak or type -> confirmation card -> save.
class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  final _text = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    ref.read(logControllerProvider.notifier).submit(_text.text);
  }

  Future<void> _confirm() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    final ok = await ref.read(logControllerProvider.notifier).confirm();
    if (!ok || !mounted) return;
    _text.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(key: Key('log-saved'), content: Text('Saved to Today')),
    );
    context.go(Routes.today);
  }

  @override
  Widget build(BuildContext context) {
    // Voice heard something but the parse failed: put it in the box to fix and resend.
    ref.listen(logControllerProvider, (_, next) {
      if (next is LogComposing && next.transcript != null) {
        _text.text = next.transcript!;
      }
    });
    final state = ref.watch(logControllerProvider);
    final controller = ref.read(logControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log'),
        actions: [
          if (state is LogReviewing)
            TextButton(
              key: const Key('log-discard'),
              onPressed: state.saving ? null : controller.discard,
              child: const Text('Discard'),
            ),
        ],
      ),
      body: switch (state) {
        LogReviewing(:final draft, :final saving, :final error) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (error != null) FormErrorBanner(error),
              ConfirmationCard(draft),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('log-confirm'),
                onPressed: saving ? null : _confirm,
                icon: saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(saving ? 'Saving…' : 'Save'),
              ),
            ],
          ),
        ),
        _ => _Composer(state: state, text: _text, onSend: _send),
      },
    );
  }
}

class _Composer extends ConsumerWidget {
  const _Composer({
    required this.state,
    required this.text,
    required this.onSend,
  });

  final LogState state;
  final TextEditingController text;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(logControllerProvider.notifier);
    final recording = state is LogRecording;
    final parsing = state is LogParsing;
    final busy = recording || parsing;
    final error = switch (state) {
      LogComposing(:final error) => error,
      _ => null,
    };

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 8),
        VoiceButton(
          state: state,
          onStart: controller.startRecording,
          onStop: controller.stopRecording,
          onCancel: controller.cancelRecording,
        ),
        const SizedBox(height: 24),
        if (error != null) FormErrorBanner(error),
        if (!busy) const _UsualMeals(),
        if (parsing) ...[
          const LinearProgressIndicator(key: Key('log-parsing')),
          const SizedBox(height: 8),
          Center(
            child: Text(
              (state as LogParsing).fromVoice
                  ? 'Listening back…'
                  : 'Reading your log…',
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (!recording)
          ValueListenableBuilder(
            valueListenable: text,
            builder: (context, value, _) => TextField(
              key: const Key('log-text'),
              controller: text,
              enabled: !busy,
              minLines: 2,
              maxLines: 5,
              maxLength: 2000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                labelText: 'Or type it',
                hintText:
                    '2 roti, dal and curd for lunch, then walked 30 minutes',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  key: const Key('log-send'),
                  tooltip: 'Send',
                  icon: const Icon(Icons.send),
                  onPressed: busy || value.text.trim().length < 2
                      ? null
                      : onSend,
                ),
              ),
            ),
          ),
        if (!busy)
          Text(
            'One sentence can hold meals, workouts, water, sleep and reminder changes.',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }
}

/// "Your usual meals": one tap makes a draft from the user's own history.
/// Hidden while loading, on error, or when there are none yet.
class _UsualMeals extends ConsumerWidget {
  const _UsualMeals();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(frequentMealsProvider).value ?? const [];
    if (meals.isEmpty) return const SizedBox.shrink();
    final controller = ref.read(logControllerProvider.notifier);
    return Padding(
      key: const Key('usual-meals'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your usual meals',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in meals)
                ActionChip(
                  key: Key('usual-${m.key}'),
                  avatar: const Icon(Icons.restaurant, size: 18),
                  label: Text(m.chipText),
                  onPressed: () => controller.useUsual(m),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
