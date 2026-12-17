import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/device_timezone.dart';
import '../domain/frequent_meal.dart';
import '../domain/pending_log.dart';
import '../domain/voice_log_draft.dart';
import 'voice_recorder.dart';

class VoiceLogRepository {
  const VoiceLogRepository(this._api);

  final ApiClient _api;

  /// POST /voice-logs (text). Nothing is saved to the diary yet.
  /// A parse failure is a ValidationException with no field errors.
  Future<VoiceLogDraft> parseText(
    String text, {
    required String timezone,
  }) async => VoiceLogDraft.fromJson(
    (await _api.postJson(
          '/voice-logs',
          data: {'text': text, 'timezone': timezone},
        ))['data']
        as Map<String, dynamic>,
  );

  /// POST /voice-logs (audio). The server transcribes with Whisper, then parses
  /// like text. "Heard nothing" is a ValidationException with an empty transcript.
  Future<VoiceLogDraft> parseAudio(
    RecordedClip clip, {
    required String timezone,
  }) async => VoiceLogDraft.fromJson(
    (await _api.postForm(
          '/voice-logs',
          FormData.fromMap({
            // A 60 s clip is ~0.5 MB: a sync read is ~1 ms and keeps this testable.
            'audio': MultipartFile.fromBytes(
              File(clip.path).readAsBytesSync(),
              filename: 'voice.m4a',
              contentType: DioMediaType('audio', 'mp4'),
            ),
            'timezone': timezone,
          }),
        ))['data']
        as Map<String, dynamic>,
  );

  /// POST /voice-logs for a log queued offline (M29), with `said_at`.
  /// Returns the raw draft JSON so it can wait on the phone until reviewed.
  Future<Map<String, dynamic>> sendPending(PendingLog log) async {
    final saidAt = log.saidAt.toUtc().toIso8601String();
    final audio = log.audioPath;
    final res = audio != null
        ? await _api.postForm(
            '/voice-logs',
            FormData.fromMap({
              'audio': MultipartFile.fromBytes(
                File(audio).readAsBytesSync(),
                filename: 'voice.m4a',
                contentType: DioMediaType('audio', 'mp4'),
              ),
              'timezone': log.timezone,
              'said_at': saidAt,
            }),
          )
        : await _api.postJson(
            '/voice-logs',
            data: {
              'text': log.text,
              'timezone': log.timezone,
              'said_at': saidAt,
            },
          );
    return res['data'] as Map<String, dynamic>;
  }

  /// GET /meals/frequent: the user's usual meals, the current slot first.
  Future<List<FrequentMeal>> frequentMeals({required String timezone}) async {
    final data =
        (await _api.getJson(
              '/meals/frequent',
              query: {'timezone': timezone},
            ))['data']
            as List;
    return [
      for (final m in data) FrequentMeal.fromJson(m as Map<String, dynamic>),
    ];
  }

  /// POST /meals/frequent/{key}/draft: a draft from a usual meal, logged now.
  /// No Groq call; confirmed like any other draft.
  Future<VoiceLogDraft> draftFromUsual(
    String key, {
    required String timezone,
  }) async => VoiceLogDraft.fromJson(
    (await _api.postJson(
          '/meals/frequent/$key/draft',
          data: {'timezone': timezone},
        ))['data']
        as Map<String, dynamic>,
  );

  /// POST /voice-logs/{id}/confirm. 409 = already saved.
  Future<void> confirm(VoiceLogDraft draft) => _api.postJson(
    '/voice-logs/${draft.id}/confirm',
    data: draft.toConfirmJson(),
  );
}

final voiceLogRepositoryProvider = Provider<VoiceLogRepository>(
  (ref) => VoiceLogRepository(ref.watch(apiClientProvider)),
);

/// Chips on the Log tab. Reloaded after every save; a failure just hides them.
final frequentMealsProvider = FutureProvider<List<FrequentMeal>>((ref) async {
  ref.watch(currentUserProvider.select((u) => u?.id));
  final tz = await ref.watch(deviceTimezoneProvider.future);
  return ref.watch(voiceLogRepositoryProvider).frequentMeals(timezone: tz);
});
