/// Client-side checks mirroring the API's Form Requests. The server stays the authority.
abstract final class AuthValidators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter your name';
    if (s.length > 100) return 'Keep it under 100 characters';
    return null;
  }

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(s)) return 'Enter a valid email';
    return null;
  }

  static String? newPassword(String? v) {
    if ((v ?? '').length < 8) return 'At least 8 characters';
    return null;
  }

  static String? password(String? v) =>
      (v ?? '').isEmpty ? 'Enter your password' : null;
}
