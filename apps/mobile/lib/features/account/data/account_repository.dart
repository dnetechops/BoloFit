import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';

/// GET /me/export and DELETE /me. Throws only ApiException subtypes.
class AccountRepository {
  const AccountRepository(this._api);

  final ApiClient _api;

  /// The whole export document (`AccountExport` in openapi.yaml).
  Future<Map<String, dynamic>> export() async =>
      (await _api.getJson('/me/export'))['data'] as Map<String, dynamic>;

  /// 422 with `errors.password` when the password is wrong.
  Future<void> delete(String password) =>
      _api.deleteJson('/me', data: {'password': password});
}

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(apiClientProvider)),
);
