import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_user.dart';
import '../../../core/auth/session_controller.dart';
import '../domain/profile_update.dart';
import '../../../app/brand_icons.g.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('logout-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok ?? false) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    String orDash(Object? v, [String suffix = '']) =>
        v == null ? '—' : '$v$suffix';
    String fmt(double? v) =>
        v == null ? '—' : (v == v.roundToDouble() ? '${v.toInt()}' : '$v');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            key: const Key('profile-edit'),
            tooltip: 'Edit profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.go('/profile/edit'),
          ),
        ],
      ),
      body: ListView(
        children: [
          ListTile(title: Text(user.name), subtitle: Text(user.email)),
          const Divider(),
          ListTile(
            title: const Text('Timezone'),
            trailing: Text(user.timezone),
          ),
          ListTile(
            title: const Text('Height'),
            trailing: Text('${fmt(user.heightCm)} cm'),
          ),
          ListTile(
            title: const Text('Weight'),
            trailing: Text('${fmt(user.weightKg)} kg'),
          ),
          ListTile(
            title: const Text('Date of birth'),
            trailing: Text(
              user.dateOfBirth == null
                  ? '—'
                  : AuthUser.formatDate(user.dateOfBirth!),
            ),
          ),
          ListTile(
            title: const Text('Sex'),
            trailing: Text(sexOptions[user.sex] ?? '—'),
          ),
          ListTile(
            title: const Text('Daily water goal'),
            trailing: Text(orDash(user.dailyWaterGoalMl, ' ml')),
          ),
          ListTile(
            title: const Text('Daily step goal'),
            trailing: Text(orDash(user.dailyStepGoal)),
          ),
          ListTile(
            key: const Key('profile-kcal-goal'),
            title: const Text('Daily calorie goal'),
            subtitle: Text(kcalTargetLine(user.kcalTarget)),
            trailing: Text(
              user.kcalTarget?.value == null
                  ? '—'
                  : '${formatKcal(user.kcalTarget!.value!)} kcal',
            ),
          ),
          ListTile(
            title: const Text('Activity'),
            trailing: Text(activityLabel(user.activityLevel)),
          ),
          const Divider(),
          ListTile(
            key: const Key('profile-health'),
            leading: const Icon(BrandIcons.heartRate),
            title: const Text('Health profile'),
            subtitle: const Text('Weight history and lab results'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/profile/health'),
          ),
          ListTile(
            key: const Key('profile-my-foods'),
            leading: const Icon(BrandIcons.nutrition),
            title: const Text('My foods'),
            subtitle: const Text('Calories you added for foods we don\'t know'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/profile/foods'),
          ),
          ListTile(
            key: const Key('profile-privacy'),
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Privacy & data'),
            subtitle: const Text('Export your data or delete your account'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/profile/privacy'),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              key: const Key('logout'),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
              onPressed: () => _confirmLogout(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}
