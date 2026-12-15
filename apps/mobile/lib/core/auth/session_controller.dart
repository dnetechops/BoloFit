import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import 'auth_repository.dart';
import 'auth_user.dart';
import 'token_storage.dart';

sealed class SessionState {
  const SessionState();
}

/// Reading secure storage on cold start (splash).
class SessionRestoring extends SessionState {
  const SessionRestoring();
}

class SignedOut extends SessionState {
  const SignedOut();
}

class SignedIn extends SessionState {
  const SignedIn(this.user, {this.needsOnboarding = false});

  final AuthUser user;

  /// True right after registering, until onboarding is saved or skipped.
  final bool needsOnboarding;
}

/// Owns the auth session: token + cached user in secure storage.
class SessionController extends Notifier<SessionState> {
  SessionStorage get _storage => ref.read(sessionStorageProvider);
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  SessionState build() {
    Future.microtask(_restore);
    return const SessionRestoring();
  }

  Future<void> _restore() async {
    final token = await _storage.read();
    final cached = await _readCachedUser();
    if (token == null || token.isEmpty || cached == null) {
      await _storage.clear();
      state = const SignedOut();
      return;
    }

    state = SignedIn(cached);
    try {
      await _save(user: await _repo.me());
    } on UnauthorizedException {
      // handleUnauthorized() already ran via the API client.
    } on ApiException {
      // Offline or server down: keep the cached user.
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    final r = await _repo.login(email: email, password: password);
    await _storage.write(r.token);
    await _save(user: r.user);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String timezone,
  }) async {
    final r = await _repo.register(
      name: name,
      email: email,
      password: password,
      timezone: timezone,
    );
    await _storage.write(r.token);
    await _save(user: r.user, needsOnboarding: true);
  }

  /// Revokes the token on the server when possible; always signs out locally.
  Future<void> signOut() async {
    try {
      await _repo.logout();
    } on ApiException {
      // Token may already be invalid or we're offline; local sign-out still happens.
    }
    await _clear();
  }

  /// The server already deleted the account and its tokens: forget it locally.
  Future<void> accountDeleted() => _clear();

  /// Called by the API client on any 401.
  Future<void> handleUnauthorized() async {
    if (state is SignedIn) await _clear();
  }

  Future<void> updateUser(AuthUser user) => _save(user: user);

  void completeOnboarding() {
    final s = state;
    if (s is SignedIn) state = SignedIn(s.user);
  }

  Future<void> _save({required AuthUser user, bool? needsOnboarding}) async {
    await _storage.writeUserJson(jsonEncode(user.toJson()));
    final current = state;
    state = SignedIn(
      user,
      needsOnboarding:
          needsOnboarding ?? (current is SignedIn && current.needsOnboarding),
    );
  }

  Future<void> _clear() async {
    await _storage.clear();
    state = const SignedOut();
  }

  Future<AuthUser?> _readCachedUser() async {
    final json = await _storage.readUserJson();
    if (json == null) return null;
    try {
      return AuthUser.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

/// Convenience for screens that only render when signed in.
final currentUserProvider = Provider<AuthUser?>((ref) {
  final s = ref.watch(sessionProvider);
  return s is SignedIn ? s.user : null;
});
