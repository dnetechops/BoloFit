import 'api_exception.dart';

/// First server-side validation message for [field], if [error] is a 422.
String? serverFieldError(Object? error, String field) {
  if (error is ValidationException) {
    final messages = error.errors[field];
    if (messages != null && messages.isNotEmpty) return messages.first;
  }
  return null;
}

/// Message for a banner: non-field failures (network, 429, 5xx, bad credentials).
String? formErrorMessage(Object? error) => switch (error) {
  null => null,
  ValidationException(:final errors) when errors.isNotEmpty => null,
  ApiException(:final message) => message,
  _ => 'Something went wrong.',
};
