import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/form_error_banner.dart';
import 'confirmation_card.dart';
import 'log_controller.dart';

/// Log tab: type (voice in Milestone 4) -> confirmation card -> save.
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
        LogComposing(:final error) => _Composer(
          text: _text,
          error: error,
          busy: false,
          onSend: _send,
        ),
        LogParsing() => _Composer(
          text: _text,
          error: null,
          busy: true,
          onSend: _send,
        ),
      },
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.text,
    required this.error,
    required this.busy,
    required this.onSend,
  });

  final TextEditingController text;
  final String? error;
  final bool busy;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 16),
        Center(
          child: Tooltip(
            message: 'Voice logging is coming soon',
            child: SizedBox.square(
              dimension: 120,
              child: IconButton.filled(
                key: const Key('log-mic'),
                iconSize: 56,
                onPressed: null, // Milestone 4: record + transcribe.
                icon: const Icon(Icons.mic),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Voice coming soon. Type it for now.',
            style: theme.textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 32),
        if (error != null) FormErrorBanner(error!),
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
              labelText: 'What did you eat or do?',
              hintText:
                  '2 roti, dal and curd for lunch, then walked 30 minutes',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                key: const Key('log-send'),
                tooltip: 'Send',
                icon: const Icon(Icons.send),
                onPressed: busy || value.text.trim().length < 2 ? null : onSend,
              ),
            ),
          ),
        ),
        if (busy) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(key: Key('log-parsing')),
          const SizedBox(height: 8),
          const Center(child: Text('Reading your log…')),
        ],
      ],
    );
  }
}
