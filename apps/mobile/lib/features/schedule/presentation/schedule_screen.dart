import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_view.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Schedule')),
    body: const PlaceholderView(
      icon: Icons.alarm,
      title: 'Meal, gym and water reminders',
      message: 'Coming soon: set your schedule once and get nudged only when you have not logged.',
    ),
  );
}
