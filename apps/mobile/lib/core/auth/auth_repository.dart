import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import 'auth_user.dart';

typedef AuthResult = ({String token, AuthUser user});

/// `/auth/*` and `GET /me`. Throws only ApiException subtypes.
class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  static const deviceName = 'mobile';

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String timezone,
  }) async => _authResult(
    await _api.postJson(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'timezone': timezone,
        'device_name': deviceName,
      },
    ),
  );

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async => _authResult(
    await _api.postJson(
      '/auth/login',
      data: {'email': email, 'password': password, 'device_name': deviceName},
    ),
  );

  Future<void> logout() => _api.postJson('/auth/logout');

  Future<AuthUser> me() async => AuthUser.fromJson(
    (await _api.getJson('/me'))['data'] as Map<String, dynamic>,
  );

  AuthResult _authResult(Map<String, dynamic> body) {
    final data = body['data'] as Map<String, dynamic>;
    return (
      token: data['token'] as String,
      user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);
