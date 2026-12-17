import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

import '../../../core/auth/session_controller.dart';
import 'profile_controller.dart';
import 'profile_form.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final save = ref.watch(profileSaveControllerProvider);
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ProfileForm(
            initial: user,
            submitLabel: 'Save',
            busy: save.isLoading,
            error: save.error,
            onSubmit: (update) async {
              final ok = await ref
                  .read(profileSaveControllerProvider.notifier)
                  .save(update);
              if (ok && context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Profile saved')));
                context.go(Routes.profile);
              }
            },
          ),
        ),
      ),
    );
  }
}
