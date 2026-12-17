import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/clock.dart';
import '../../../core/config/device_timezone.dart';
import '../../dashboard/presentation/today_controller.dart';
import '../../schedule/presentation/schedule_controller.dart';
import '../../my_foods/domain/own_food.dart';
import '../data/voice_log_repository.dart';
import '../data/voice_recorder.dart';
import '../domain/frequent_meal.dart';
import 'offline_queue.dart';
import '../domain/voice_log_draft.dart';
import '../../history/presentation/history_controller.dart';

sealed class LogState {
  const LogState();
}

/// Text box visible. [error] = why the last send or save failed.
/// [transcript] = what voice heard when the parse failed, to edit and resend as text.
/// [notice] = a neutral message, e.g. the last log was kept to send later.
class LogComposing extends LogState {
  const LogComposing({this.error, this.transcript, this.notice});

  final String? error;
  final String? transcript;
  final String? notice;
}

/// Shown when a log is kept on the phone to send later (M29).
const offlineNotice =
    "You're offline. Saved on this phone: it will be sent when you're back online, then wait here for you to check.";

/// Mic is on. [level] 0..1 drives the pulse.
class LogRecording extends LogState {
  const LogRecording({this.elapsed = Duration.zero, this.level = 0});

  final Duration elapsed;
  final double level;
}

class LogParsing extends LogState {
  const LogParsing({this.fromVoice = false});

  final bool fromVoice;
}

/// Confirmation card visible.
class LogReviewing extends LogState {
  const LogReviewing(this.draft, {this.saving = false, this.error});

  final VoiceLogDraft draft;
  final bool saving;
  final String? error;
}

/// Longest clip. Auto-stops and sends at this point.
const maxRecording = Duration(seconds: 60);

/// Shorter clips are dropped (an accidental tap, not speech).
const minRecording = Duration(milliseconds: 800);

/// Text or voice -> draft -> edit -> confirm. All card edits go through here.
class LogController extends Notifier<LogState> {
  Timer? _ticker;
  StreamSubscription<double>? _levels;
  var _elapsed = Duration.zero;
  static const _tick = Duration(milliseconds: 250);

  @override
  LogState build() {
    // A new user (logout/login) never sees the previous user's draft.
    ref.watch(currentUserProvider.select((u) => u?.id));
    ref.onDispose(_stopTicking);
    return const LogComposing();
  }

  VoiceRecorder get _recorder => ref.read(voiceRecorderProvider);

  /// Mic tap. Asks for permission on first use.
  Future<void> startRecording() async {
    if (state is! LogComposing) return;
    if (!await _recorder.requestPermission()) {
      state = const LogComposing(
        error: 'Microphone access is off. Turn it on in Settings, or type instead.',
      );
      return;
    }
    try {
      await _recorder.start();
    } on Object {
      state = const LogComposing(error: "Couldn't start the microphone.");
      return;
    }
    state = const LogRecording();
    _elapsed = Duration.zero;
    _levels = _recorder.levels().listen((l) {
      final s = state;
      if (s is LogRecording) {
        state = LogRecording(elapsed: s.elapsed, level: l);
      }
    });
    // Counted in ticks (not a Stopwatch) so tests can drive it with fake time.
    // The recorder measures the clip's real duration.
    _ticker = Timer.periodic(_tick, (_) {
      final s = state;
      if (s is! LogRecording) return;
      _elapsed += _tick;
      if (_elapsed >= maxRecording) {
        stopRecording();
      } else {
        state = LogRecording(elapsed: _elapsed, level: s.level);
      }
    });
  }

  /// Stop tap (or the 60 s limit): upload, transcribe, parse.
  Future<void> stopRecording() async {
    if (state is! LogRecording) return;
    _stopTicking();
    state = const LogParsing(fromVoice: true);

    RecordedClip? clip;
    try {
      clip = await _recorder.stop();
    } on Object {
      clip = null;
    }
    if (clip == null) {
      state = const LogComposing(error: "Couldn't save the recording.");
      return;
    }
    if (clip.duration < minRecording) {
      await deleteClip(clip);
      state = const LogComposing(
        error: 'That was too short. Tap the mic, speak, then tap stop.',
      );
      return;
    }

    final saidAt = ref.read(clockProvider)();
    final tz = await ref.read(deviceTimezoneProvider.future);
    var kept = false;
    try {
      final draft = await ref
          .read(voiceLogRepositoryProvider)
          .parseAudio(clip, timezone: tz);
      state = _review(draft);
    } on NetworkException {
      // Offline: the clip waits in app-private storage until it is sent.
      await ref
          .read(offlineQueueProvider.notifier)
          .enqueue(timezone: tz, saidAt: saidAt, clipPath: clip.path);
      kept = true;
      state = const LogComposing(notice: offlineNotice);
    } on ValidationException catch (e) {
      final heard = e.body['transcript'];
      state = LogComposing(
        error: e.message,
        transcript: heard is String && heard.isNotEmpty ? heard : null,
      );
    } on ApiException catch (e) {
      state = LogComposing(error: e.message);
    } finally {
      if (!kept) await deleteClip(clip);
    }
  }

  /// Cancel tap: discard the clip, send nothing.
  Future<void> cancelRecording() async {
    if (state is! LogRecording) return;
    _stopTicking();
    state = const LogComposing();
    try {
      await _recorder.cancel();
    } on Object {
      // Nothing to clean up.
    }
  }

  void _stopTicking() {
    _ticker?.cancel();
    _ticker = null;
    _levels?.cancel();
    _levels = null;
  }

  LogState _review(VoiceLogDraft draft) =>
      draft.entries.isEmpty &&
          draft.scheduleChanges.isEmpty &&
          draft.unclear.isEmpty
      ? const LogComposing(
          error: 'Nothing to log in that. Try "2 roti and dal for lunch, walked 30 minutes".',
        )
      : LogReviewing(draft);

  Future<void> submit(String text) async {
    final t = text.trim();
    if (t.length < 2 || state is! LogComposing) return;

    state = const LogParsing();
    final saidAt = ref.read(clockProvider)();
    final tz = await ref.read(deviceTimezoneProvider.future);
    try {
      final draft = await ref
          .read(voiceLogRepositoryProvider)
          .parseText(t, timezone: tz);
      state = _review(draft);
    } on NetworkException {
      await ref
          .read(offlineQueueProvider.notifier)
          .enqueue(timezone: tz, saidAt: saidAt, text: t);
      state = const LogComposing(notice: offlineNotice);
    } on ApiException catch (e) {
      state = LogComposing(error: e.message);
    }
  }

  /// Opens a log that waited offline: its draft card, or (if the server
  /// couldn't read it) its text in the box to fix and resend.
  Future<void> openPending(String id) async {
    if (state is! LogComposing) return;
    final log = await ref.read(offlineQueueProvider.notifier).take(id);
    if (log == null || state is! LogComposing) return;
    final draft = log.draft;
    state = draft != null
        ? _review(VoiceLogDraft.fromJson(draft))
        : LogComposing(error: log.error, transcript: log.text);
  }

  /// A usual-meal chip: a draft from the user's history (no Groq), then the
  /// normal card.
  Future<void> useUsual(FrequentMeal meal) async {
    if (state is! LogComposing) return;
    state = const LogParsing();
    try {
      final tz = await ref.read(deviceTimezoneProvider.future);
      final draft = await ref
          .read(voiceLogRepositoryProvider)
          .draftFromUsual(meal.key, timezone: tz);
      state = _review(draft);
    } on ApiException catch (e) {
      state = LogComposing(error: e.message);
    }
  }

  void discard() => state = const LogComposing();

  void updateEntry(DraftEntry entry) => _edit(
    (d) => d.copyWith(
      entries: [for (final e in d.entries) e.id == entry.id ? entry : e],
    ),
  );

  void removeEntry(int id) => _edit(
    (d) => d.copyWith(entries: [...d.entries.where((e) => e.id != id)]),
  );

  void updateFoodItem(int entryId, int index, FoodItemDraft item) => _editMeal(
    entryId,
    (m) => m.copyWith(items: [...m.items]..[index] = item),
  );

  void addFoodItem(int entryId) => _editMeal(
    entryId,
    (m) => m.copyWith(
      items: [
        ...m.items,
        const FoodItemDraft(name: ''),
      ],
    ),
  );

  void removeFoodItem(int entryId, int index) => _editMeal(
    entryId,
    (m) => m.copyWith(items: [...m.items]..removeAt(index)),
  );

  /// The user added calories for a food (M26): every unknown item of it on
  /// the card with the same name and unit shows them now.
  void applyOwnFood(String name, String? unit, double kcalPerQty) => _edit(
    (d) => d.copyWith(
      entries: [
        for (final e in d.entries)
          e is MealDraft
              ? e.copyWith(
                  items: [
                    for (final i in e.items)
                      i.kcal == null &&
                              normalizeFoodName(i.name) ==
                                  normalizeFoodName(name) &&
                              normalizeUnit(i.unit) == normalizeUnit(unit)
                          ? i.withOwnKcal(kcalPerQty)
                          : i,
                  ],
                )
              : e,
      ],
    ),
  );

  void toggleScheduleChange(int index, bool enabled) => _edit(
    (d) => d.copyWith(
      scheduleChanges: [...d.scheduleChanges]
        ..[index] = d.scheduleChanges[index].withEnabled(enabled),
    ),
  );

  /// Saves the card. Returns true on success (the screen shows a snackbar).
  Future<bool> confirm() async {
    final s = state;
    if (s is! LogReviewing || s.saving) return false;
    if (s.draft.isEmpty) {
      state = LogReviewing(s.draft, error: 'Nothing left to save.');
      return false;
    }

    state = LogReviewing(s.draft, saving: true);
    try {
      await ref.read(voiceLogRepositoryProvider).confirm(s.draft);
      ref.invalidate(todayProvider);
      ref.invalidate(frequentMealsProvider);
      invalidateHistory(ref);
      if (s.draft.scheduleChanges.any((c) => c.enabled)) {
        // New schedules from voice: reload and re-plan reminders.
        ref.invalidate(scheduleControllerProvider);
      }
      state = const LogComposing();
      return true;
    } on ApiException catch (e) {
      if (e is ServerException && e.statusCode == 409) {
        // Saved by an earlier tap (e.g. a retry after a timeout).
        ref.invalidate(todayProvider);
        invalidateHistory(ref);
        state = const LogComposing(error: 'This log was already saved.');
      } else {
        state = LogReviewing(s.draft, error: e.message);
      }
      return false;
    }
  }

  void _edit(VoiceLogDraft Function(VoiceLogDraft) change) {
    final s = state;
    if (s is LogReviewing && !s.saving) state = LogReviewing(change(s.draft));
  }

  void _editMeal(int entryId, MealDraft Function(MealDraft) change) => _edit(
    (d) => d.copyWith(
      entries: [
        for (final e in d.entries)
          e is MealDraft && e.id == entryId ? change(e) : e,
      ],
    ),
  );
}

final logControllerProvider = NotifierProvider<LogController, LogState>(
  LogController.new,
);
