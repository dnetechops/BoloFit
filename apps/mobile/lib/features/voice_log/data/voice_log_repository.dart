import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/voice_log_draft.dart';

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

  /// POST /voice-logs/{id}/confirm. 409 = already saved.
  Future<void> confirm(VoiceLogDraft draft) => _api.postJson(
    '/voice-logs/${draft.id}/confirm',
    data: draft.toConfirmJson(),
  );
}

final voiceLogRepositoryProvider = Provider<VoiceLogRepository>(
  (ref) => VoiceLogRepository(ref.watch(apiClientProvider)),
);
