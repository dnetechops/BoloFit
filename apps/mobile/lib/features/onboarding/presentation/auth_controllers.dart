import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/config/device_timezone.dart';

/// Submit state for the login form. Errors are ApiException subtypes.
class LoginController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> submit({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(sessionProvider.notifier)
          .signIn(email: email.trim(), password: password),
    );
  }
}

class RegisterController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> submit({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final timezone = await ref.read(deviceTimezoneProvider.future);
      await ref
          .read(sessionProvider.notifier)
          .register(
            name: name.trim(),
            email: email.trim(),
            password: password,
            timezone: timezone,
          );
    });
  }
}

final loginControllerProvider =
    NotifierProvider.autoDispose<LoginController, AsyncValue<void>>(
      LoginController.new,
    );

final registerControllerProvider =
    NotifierProvider.autoDispose<RegisterController, AsyncValue<void>>(
      RegisterController.new,
    );
