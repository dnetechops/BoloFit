import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/session_controller.dart';
import '../../profile/presentation/profile_controller.dart';
import '../../profile/presentation/profile_form.dart';

/// One step after registering: profile basics + timezone. Skippable.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final save = ref.watch(profileSaveControllerProvider);
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('A few basics')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Hi ${user.name}! These help with calorie and step goals. '
                'All optional except your timezone, and you can change them later.',
              ),
              const SizedBox(height: 24),
              ProfileForm(
                initial: user,
                showName: false,
                submitLabel: 'Save and continue',
                busy: save.isLoading,
                error: save.error,
                onSubmit: (update) async {
                  final ok = await ref
                      .read(profileSaveControllerProvider.notifier)
                      .save(update);
                  if (ok) {
                    ref.read(sessionProvider.notifier).completeOnboarding();
                  }
                },
                secondaryAction: TextButton(
                  key: const Key('onboarding-skip'),
                  onPressed: save.isLoading
                      ? null
                      : () => ref
                            .read(sessionProvider.notifier)
                            .completeOnboarding(),
                  child: const Text('Skip for now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
