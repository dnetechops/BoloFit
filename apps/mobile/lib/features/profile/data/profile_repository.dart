import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/auth_user.dart';
import '../domain/profile_update.dart';

class ProfileRepository {
  const ProfileRepository(this._api);

  final ApiClient _api;

  Future<AuthUser> update(ProfileUpdate update) async => AuthUser.fromJson(
    (await _api.patchJson('/me', data: update.toJson()))['data']
        as Map<String, dynamic>,
  );
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);
