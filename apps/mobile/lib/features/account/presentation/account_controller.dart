import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/config/env.dart';
import '../data/account_repository.dart';
import '../data/device_actions.dart';
import '../domain/privacy.dart';

/// Privacy actions. Throws ApiException; the screen shows it.
class AccountController {
  AccountController(this._ref);

  final Ref _ref;

  /// Downloads the export and hands it to the share sheet.
  Future<void> exportData({DateTime? now}) async {
    final data = await _ref.read(accountRepositoryProvider).export();
    final name = exportFileName(
      _ref.read(envProvider).appName,
      now ?? DateTime.now(),
    );
    await _ref.read(deviceActionsProvider).shareJson(name, prettyJson(data));
  }

  /// Deletes the account on the server. Wrong password: ValidationException
  /// on `password`. Call [signOutDeleted] next (after closing any dialog).
  Future<void> deleteAccount(String password) =>
      _ref.read(accountRepositoryProvider).delete(password);

  /// Forgets the deleted account here; the router goes to sign-in and
  /// reminders are cancelled, as on any sign-out.
  Future<void> signOutDeleted() =>
      _ref.read(sessionProvider.notifier).accountDeleted();

  Future<bool> openPolicy() => _ref
      .read(deviceActionsProvider)
      .openUrl(privacyPolicyUrl(_ref.read(envProvider).apiBaseUrl));
}

final accountControllerProvider = Provider<AccountController>(
  AccountController.new,
);
