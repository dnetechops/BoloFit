import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_controller.dart';
import '../data/profile_repository.dart';
import '../domain/profile_update.dart';

/// Saves the profile form (onboarding and edit screens).
class ProfileSaveController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Returns true on success.
  Future<bool> save(ProfileUpdate update) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref.read(profileRepositoryProvider).update(update);
      await ref.read(sessionProvider.notifier).updateUser(user);
    });
    return !state.hasError;
  }
}

final profileSaveControllerProvider =
    NotifierProvider.autoDispose<ProfileSaveController, AsyncValue<void>>(
      ProfileSaveController.new,
    );
