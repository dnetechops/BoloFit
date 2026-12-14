import 'package:material_ui/material_ui.dart';

import 'log_controller.dart';

/// Big mic. Tap to start, tap again to stop and send; Cancel discards.
/// The ring grows with the input level so users can see they're being heard.
class VoiceButton extends StatelessWidget {
  const VoiceButton({
    required this.state,
    required this.onStart,
    required this.onStop,
    required this.onCancel,
    super.key,
  });

  final LogState state;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onCancel;

  static const _size = 120.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = state;

    if (s is LogRecording) {
      final left = maxRecording - s.elapsed;
      return Column(
        children: [
          SizedBox.square(
            dimension: _size * 1.6,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: _size * (1 + 0.6 * s.level),
                  height: _size * (1 + 0.6 * s.level),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.error.withValues(alpha: 0.18),
                  ),
                ),
                SizedBox.square(
                  dimension: _size,
                  child: IconButton.filled(
                    key: const Key('log-mic-stop'),
                    tooltip: 'Stop and send',
                    iconSize: 56,
                    style: IconButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    ),
                    onPressed: onStop,
                    icon: const Icon(Icons.stop),
                  ),
                ),
              ],
            ),
          ),
          Text(
            _clock(s.elapsed),
            key: const Key('log-recording-timer'),
            style: theme.textTheme.headlineSmall,
          ),
          Text(
            left <= const Duration(seconds: 10)
                ? 'Stopping in ${(left.inMilliseconds / 1000).ceil()}s'
                : 'Listening… tap stop when done',
            style: theme.textTheme.bodySmall,
          ),
          TextButton(
            key: const Key('log-mic-cancel'),
            onPressed: onCancel,
            child: const Text('Cancel'),
          ),
        ],
      );
    }

    final enabled = s is LogComposing;
    return Column(
      children: [
        SizedBox.square(
          dimension: _size,
          child: IconButton.filled(
            key: const Key('log-mic'),
            tooltip: 'Speak',
            iconSize: 56,
            onPressed: enabled ? onStart : null,
            icon: const Icon(Icons.mic),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap and say what you ate or did',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

String _clock(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
