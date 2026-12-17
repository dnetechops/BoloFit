import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/clock.dart';
import '../data/pending_log_store.dart';
import '../data/voice_log_repository.dart';
import '../domain/pending_log.dart';

/// How often to retry while something waits (also on app open and resume).
const offlineRetryEvery = Duration(seconds: 30);

/// Logs said or typed offline (M29), oldest first. Each waits on the phone,
/// is sent when the network is back, then waits as a draft to review.
/// Signing out clears the queue and deletes any waiting clips.
class OfflineQueue extends Notifier<List<PendingLog>> {
  PendingLogStore get _store => ref.read(pendingLogStoreProvider);
  int? _userId;
  Timer? _retry;
  bool _flushing = false;
  final _random = Random();

  @override
  List<PendingLog> build() {
    // User id when signed in, 0 when signed out, null while restoring.
    final who = ref.watch(
      sessionProvider.select(
        (s) => switch (s) {
          SignedIn(:final user) => user.id,
          SignedOut() => 0,
          SessionRestoring() => null,
        },
      ),
    );
    _userId = who == 0 ? null : who;
    ref.onDispose(_stopRetry);
    if (_userId != null) {
      Future.microtask(_load);
    } else if (who == 0) {
      Future.microtask(_clearAll);
    }
    return const [];
  }

  int get waiting => state.where((l) => l.isWaiting).length;

  Future<void> _load() async {
    final userId = _userId;
    final all = await _store.read();
    // Another account's leftovers (a sign-out the app never saw) are dropped.
    final mine = [
      for (final l in all)
        if (l.userId == userId) l,
    ];
    for (final l in all) {
      if (l.userId != userId && l.audioPath != null) {
        await _store.deleteClip(l.audioPath!);
      }
    }
    if (!ref.mounted || userId != _userId) return;
    state = mine;
    if (mine.length != all.length) await _store.write(mine);
    await flush();
  }

  Future<void> _clearAll() async {
    _stopRetry();
    final all = await _store.read();
    for (final l in all) {
      if (l.audioPath != null) await _store.deleteClip(l.audioPath!);
    }
    if (all.isNotEmpty) await _store.write(const []);
    if (ref.mounted) state = const [];
  }

  /// Keeps a log that couldn't be sent. A voice clip moves to app-private
  /// storage until it is sent.
  Future<void> enqueue({
    required String timezone,
    required DateTime saidAt,
    String? text,
    String? clipPath,
  }) async {
    final userId = _userId;
    if (userId == null) return;
    final id = '${saidAt.microsecondsSinceEpoch}-${_random.nextInt(1 << 31)}';
    final audio = clipPath == null ? null : await _store.keepClip(clipPath, id);
    state = [
      ...state,
      PendingLog(
        id: id,
        userId: userId,
        saidAt: saidAt.toUtc(),
        timezone: timezone,
        text: text,
        audioPath: audio,
      ),
    ];
    await _store.write(state);
    _scheduleRetry();
  }

  /// Sends waiting logs, oldest first. Stops at the first network error.
  Future<void> flush() async {
    if (_flushing || _userId == null) return;
    _flushing = true;
    try {
      final now = ref.read(clockProvider)().toUtc();
      for (final log in [...state.where((l) => l.isWaiting)]) {
        if (now.difference(log.saidAt) > pendingMaxAge) {
          await _answer(
            log,
            error: 'Not sent: over 7 days old. Edit it to log it now.',
          );
          continue;
        }
        try {
          final draft = await ref
              .read(voiceLogRepositoryProvider)
              .sendPending(log);
          await _answer(log, draft: draft);
        } on ValidationException catch (e) {
          final heard = e.body['transcript'];
          await _answer(
            log,
            error: e.message,
            text: heard is String && heard.isNotEmpty ? heard : null,
          );
        } on ServerException catch (e) {
          if (e.statusCode >= 500) break; // Server trouble: try again later.
          await _answer(log, error: e.message);
        } on ApiException {
          break; // Offline, rate limited or signed out: try again later.
        }
        if (!ref.mounted) return;
      }
    } finally {
      _flushing = false;
    }
    if (ref.mounted) _scheduleRetry();
  }

  /// Takes a log out of the queue (to review, edit or discard it).
  Future<PendingLog?> take(String id) async {
    final log = state.where((l) => l.id == id).firstOrNull;
    if (log == null) return null;
    if (log.audioPath != null) await _store.deleteClip(log.audioPath!);
    state = [...state.where((l) => l.id != id)];
    await _store.write(state);
    _scheduleRetry();
    return log;
  }

  Future<void> _answer(
    PendingLog log, {
    Map<String, dynamic>? draft,
    String? error,
    String? text,
  }) async {
    // Audio is never kept once the server has it (or has refused it).
    if (log.audioPath != null) await _store.deleteClip(log.audioPath!);
    if (!ref.mounted) return;
    final done = log.answered(draft: draft, error: error, text: text);
    state = [
      for (final l in state)
        if (l.id == log.id) done else l,
    ];
    await _store.write(state);
  }

  void _scheduleRetry() {
    if (waiting == 0) {
      _stopRetry();
    } else {
      _retry ??= Timer.periodic(offlineRetryEvery, (_) => flush());
    }
  }

  void _stopRetry() {
    _retry?.cancel();
    _retry = null;
  }
}

final offlineQueueProvider = NotifierProvider<OfflineQueue, List<PendingLog>>(
  OfflineQueue.new,
);
