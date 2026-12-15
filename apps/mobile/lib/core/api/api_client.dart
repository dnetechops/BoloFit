import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_controller.dart';
import '../auth/token_storage.dart';
import '../config/env.dart';
import 'api_exception.dart';

/// Single HTTP entry point. Adds the bearer token, maps errors to [ApiException].
class ApiClient {
  ApiClient({
    required String baseUrl,
    required TokenStorage tokens,
    void Function()? onUnauthorized,
    Dio? dio,
  }) : dio = dio ?? Dio() {
    this.dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 30)
      ..headers['Accept'] = 'application/json';

    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokens.read();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (e, handler) {
          if (e.response?.statusCode == 401) onUnauthorized?.call();
          handler.next(e);
        },
      ),
    );
  }

  final Dio dio;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) =>
      _guard(() => dio.get<Map<String, dynamic>>(path, queryParameters: query));

  Future<Map<String, dynamic>> postJson(String path, {Object? data}) =>
      _guard(() => dio.post<Map<String, dynamic>>(path, data: data));

  /// Multipart upload (voice clips). Longer timeouts: upload + transcription + parse.
  Future<Map<String, dynamic>> postForm(String path, FormData data) => _guard(
    () => dio.post<Map<String, dynamic>>(
      path,
      data: data,
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
      ),
    ),
  );

  Future<void> deleteJson(String path, {Object? data}) =>
      _guard(() => dio.delete<Map<String, dynamic>>(path, data: data));

  Future<Map<String, dynamic>> patchJson(String path, {Object? data}) =>
      _guard(() => dio.patch<Map<String, dynamic>>(path, data: data));

  Future<Map<String, dynamic>> _guard(
    Future<Response<Map<String, dynamic>>> Function() call,
  ) async {
    try {
      final res = await call();
      return res.data ?? const {};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

/// Raw Dio instance. Tests override this to plug in a fake adapter.
final dioProvider = Provider<Dio>((ref) => Dio());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    dio: ref.watch(dioProvider),
    baseUrl: ref.watch(envProvider).apiBaseUrl,
    tokens: ref.watch(tokenStorageProvider),
    // Any 401 ends the session. Read lazily: the session depends on this client.
    onUnauthorized: () =>
        ref.read(sessionProvider.notifier).handleUnauthorized(),
  );
});
