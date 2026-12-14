import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/device_timezone.dart';
import '../../dashboard/presentation/today_controller.dart';
import '../data/voice_log_repository.dart';
import '../domain/voice_log_draft.dart';

sealed class LogState {
  const LogState();
}

/// Text box visible. [error] = why the last send or save failed.
class LogComposing extends LogState {
  const LogComposing({this.error});

  final String? error;
}

class LogParsing extends LogState {
  const LogParsing();
}

/// Confirmation card visible.
class LogReviewing extends LogState {
  const LogReviewing(this.draft, {this.saving = false, this.error});

  final VoiceLogDraft draft;
  final bool saving;
  final String? error;
}

/// Send text -> draft -> edit -> confirm. All card edits go through here.
class LogController extends Notifier<LogState> {
  @override
  LogState build() {
    // A new user (logout/login) never sees the previous user's draft.
    ref.watch(currentUserProvider.select((u) => u?.id));
    return const LogComposing();
  }

  Future<void> submit(String text) async {
    final t = text.trim();
    if (t.length < 2 || state is LogParsing) return;

    state = const LogParsing();
    try {
      final tz = await ref.read(deviceTimezoneProvider.future);
      final draft = await ref
          .read(voiceLogRepositoryProvider)
          .parseText(t, timezone: tz);
      state =
          draft.entries.isEmpty &&
              draft.scheduleChanges.isEmpty &&
              draft.unclear.isEmpty
          ? const LogComposing(
              error: 'Nothing to log in that. Try "2 roti and dal for lunch, walked 30 minutes".',
            )
          : LogReviewing(draft);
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
      state = const LogComposing();
      return true;
    } on ApiException catch (e) {
      if (e is ServerException && e.statusCode == 409) {
        // Saved by an earlier tap (e.g. a retry after a timeout).
        ref.invalidate(todayProvider);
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
