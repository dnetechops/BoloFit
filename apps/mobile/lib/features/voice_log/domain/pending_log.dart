/// A log said or typed while offline (M29). It waits on the phone, is sent
/// when the network is back (with [saidAt], so "this morning" still means the
/// morning it was said), and then waits as a draft for the user to review.
/// Nothing reaches the diary until the user confirms the card.
class PendingLog {
  const PendingLog({
    required this.id,
    required this.userId,
    required this.saidAt,
    required this.timezone,
    this.text,
    this.audioPath,
    this.draft,
    this.error,
  });

  final String id;
  final int userId;

  /// UTC.
  final DateTime saidAt;
  final String timezone;

  /// Typed text, or what voice heard when the server couldn't parse it.
  final String? text;

  /// App-private copy of the clip; deleted as soon as it is sent.
  final String? audioPath;

  /// The server's draft JSON once sent (`data` of POST /voice-logs).
  final Map<String, dynamic>? draft;

  /// Why it couldn't become a draft. [text] (if any) is kept to edit and resend.
  final String? error;

  bool get isVoice => audioPath != null;
  bool get isWaiting => draft == null && error == null;
  bool get isReady => draft != null;
  bool get isFailed => error != null;

  /// Sent and answered: the clip is gone, the draft or the error is kept.
  PendingLog answered({
    Map<String, dynamic>? draft,
    String? error,
    String? text,
  }) => PendingLog(
    id: id,
    userId: userId,
    saidAt: saidAt,
    timezone: timezone,
    text: text ?? this.text,
    draft: draft,
    error: error,
  );

  factory PendingLog.fromJson(Map<String, dynamic> json) => PendingLog(
    id: json['id'] as String,
    userId: json['user_id'] as int,
    saidAt: DateTime.parse(json['said_at'] as String).toUtc(),
    timezone: json['timezone'] as String,
    text: json['text'] as String?,
    audioPath: json['audio_path'] as String?,
    draft: json['draft'] as Map<String, dynamic>?,
    error: json['error'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'said_at': saidAt.toUtc().toIso8601String(),
    'timezone': timezone,
    'text': text,
    'audio_path': audioPath,
    'draft': draft,
    'error': error,
  };
}

/// The API refuses logs older than this; the phone gives up on them too.
const pendingMaxAge = Duration(days: 7);
