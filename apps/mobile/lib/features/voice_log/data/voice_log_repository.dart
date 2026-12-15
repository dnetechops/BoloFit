import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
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

  /// POST /voice-logs/{id}/confirm. 409 = already saved.
  Future<void> confirm(VoiceLogDraft draft) => _api.postJson(
    '/voice-logs/${draft.id}/confirm',
    data: draft.toConfirmJson(),
  );
}

final voiceLogRepositoryProvider = Provider<VoiceLogRepository>(
  (ref) => VoiceLogRepository(ref.watch(apiClientProvider)),
);
