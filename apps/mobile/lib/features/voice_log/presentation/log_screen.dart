import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_view.dart';

class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Log')),
    body: const PlaceholderView(
      icon: Icons.mic_none,
      title: 'Log by voice or text',
      message:
          'Coming in the next milestone: say or type what you ate and did.',
    ),
  );
}
