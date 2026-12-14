import 'package:dio/dio.dart';

/// Every API failure the UI can see. Repositories throw only these.
sealed class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final serverMessage = body is Map && body['message'] is String
        ? body['message'] as String
        : null;

    if (status == null) {
      return NetworkException(switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'The server took too long to respond.',
        _ => 'Cannot reach the server. Check your connection.',
      });
    }

    return switch (status) {
      401 => UnauthorizedException(serverMessage ?? 'Please log in again.'),
      422 => ValidationException(
        serverMessage ?? 'Some fields are invalid.',
        _errors(body),
        body: body is Map<String, dynamic> ? body : const {},
      ),
      429 => RateLimitedException(
        serverMessage ?? 'Too many requests. Try again shortly.',
      ),
      _ => ServerException(
        status,
        serverMessage ?? 'Something went wrong ($status).',
      ),
    };
  }

  static Map<String, List<String>> _errors(Object? body) {
    if (body is! Map || body['errors'] is! Map) return const {};
    return (body['errors'] as Map).map(
      (k, v) =>
          MapEntry(k.toString(), (v as List).map((e) => e.toString()).toList()),
    );
  }

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends ApiException {
  const NetworkException(super.message);
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException(super.message);
}

class ValidationException extends ApiException {
  const ValidationException(super.message, this.errors, {this.body = const {}});

  final Map<String, List<String>> errors;

  /// The full 422 body, for endpoints that return more than field errors
  /// (POST /voice-logs returns the `transcript` it could not parse).
  final Map<String, dynamic> body;
}

class RateLimitedException extends ApiException {
  const RateLimitedException(super.message);
}

class ServerException extends ApiException {
  const ServerException(this.statusCode, String message) : super(message);

  final int statusCode;
}
