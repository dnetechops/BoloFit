import 'package:bolofit/app/router.dart';
import 'package:bolofit/core/auth/auth_user.dart';
import 'package:bolofit/core/auth/session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const user = AuthUser(id: 1, name: 'A', email: 'a@x.com', timezone: 'UTC');

  test('restoring always shows the splash', () {
    expect(sessionRedirect(const SessionRestoring(), '/today'), '/splash');
    expect(sessionRedirect(const SessionRestoring(), '/splash'), isNull);
  });

  test('signed out can only see login and register', () {
    expect(sessionRedirect(const SignedOut(), '/today'), '/login');
    expect(sessionRedirect(const SignedOut(), '/profile/edit'), '/login');
    expect(sessionRedirect(const SignedOut(), '/register'), isNull);
    expect(sessionRedirect(const SignedOut(), '/login'), isNull);
  });

  test('new users are held on onboarding', () {
    const s = SignedIn(user, needsOnboarding: true);
    expect(sessionRedirect(s, '/today'), '/onboarding');
    expect(sessionRedirect(s, '/onboarding'), isNull);
  });

  test('signed in users skip auth screens', () {
    const s = SignedIn(user);
    expect(sessionRedirect(s, '/login'), '/today');
    expect(sessionRedirect(s, '/splash'), '/today');
    expect(sessionRedirect(s, '/onboarding'), '/today');
    expect(sessionRedirect(s, '/profile/edit'), isNull);
  });
}
