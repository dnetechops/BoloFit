import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bolofit/core/auth/token_storage.dart';
import 'package:bolofit/features/schedule/data/reminder_scheduler.dart';
import 'package:bolofit/features/schedule/domain/reminder_plan.dart';
import 'package:bolofit/features/voice_log/data/voice_recorder.dart';
import 'package:dio/dio.dart';

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}

class MemorySessionStorage extends MemoryTokenStorage
    implements SessionStorage {
  MemorySessionStorage({String? token, this.userJson}) : super(token);

  String? userJson;

  @override
  Future<String?> readUserJson() async => userJson;

  @override
  Future<void> writeUserJson(String json) async => userJson = json;

  @override
  Future<void> clear() async {
    await super.clear();
    userJson = null;
  }
}

/// Answers every request with [status] and [body]; records the last request.
/// A null [status] simulates a connection failure.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter({this.status = 200, this.body = const {}});

  int? status;
  Object body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    final code = status;
    if (code == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return _json(code, body);
  }

  @override
  void close({bool force = false}) {}
}

typedef FakeResponse = (int status, Object? body);

/// Routes "METHOD /path" to canned responses and records every request.
/// Unrouted requests fail the test loudly with a 599.
class FakeApi implements HttpClientAdapter {
  final routes = <String, FakeResponse Function(RequestOptions)>{};
  final requests = <RequestOptions>[];

  void on(String route, int status, [Object? body]) =>
      routes[route] = (_) => (status, body);

  List<RequestOptions> calls(String route) =>
      requests.where((r) => '${r.method} ${r.path}' == route).toList();

  Map<String, dynamic> lastBody(String route) =>
      calls(route).last.data as Map<String, dynamic>;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final handler = routes['${options.method} ${options.path}'];
    if (handler == null) {
      return _json(599, {
        'message': 'unrouted ${options.method} ${options.path}',
      });
    }
    final (status, body) = handler(options);
    return _json(status, body);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  body == null ? '' : jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, dynamic> userJson({
  int id = 1,
  String name = 'Asha',
  String email = 'asha@example.com',
  String timezone = 'Asia/Kolkata',
  double? heightCm,
}) => {
  'id': id,
  'name': name,
  'email': email,
  'timezone': timezone,
  'height_cm': heightCm,
  'weight_kg': null,
  'date_of_birth': null,
  'sex': null,
  'daily_water_goal_ml': 2500,
  'daily_step_goal': 8000,
  'created_at': '2026-12-14T10:00:00+00:00',
};

/// GET /days/{date} body (`Day` in openapi.yaml). Empty day by default.
Map<String, dynamic> dayJson({
  num kcalIn = 0,
  bool kcalIncomplete = false,
  int waterMl = 0,
  num exerciseMin = 0,
  List<Map<String, dynamic>> meals = const [],
  List<Map<String, dynamic>> exercises = const [],
}) => {
  'date': '2026-12-14',
  'timezone': 'Asia/Kolkata',
  'totals': {
    'kcal_in': kcalIn,
    'kcal_incomplete': kcalIncomplete,
    'water_ml': waterMl,
    'water_goal_ml': 2500,
    'exercise_min': exerciseMin,
    'sleep_hours': 0,
  },
  'meals': meals,
  'exercises': exercises,
  'water': <Object>[],
  'sleep': <Object>[],
};

/// Stands in for the microphone. Writes a small real file on stop so uploads work.
class FakeVoiceRecorder implements VoiceRecorder {
  bool permission = true;
  bool failStart = false;
  Duration clipDuration = const Duration(seconds: 3);
  final calls = <String>[];
  final levelStream = StreamController<double>.broadcast();
  final clips = <RecordedClip>[];

  @override
  Future<bool> requestPermission() async {
    calls.add('permission');
    return permission;
  }

  @override
  Future<void> start() async {
    calls.add('start');
    if (failStart) throw StateError('mic busy');
  }

  @override
  Future<RecordedClip?> stop() async {
    calls.add('stop');
    final file = File(
      '${Directory.systemTemp.createTempSync('voice').path}/clip.m4a',
    )..writeAsBytesSync(List.filled(64, 7));
    final clip = RecordedClip(path: file.path, duration: clipDuration);
    clips.add(clip);
    return clip;
  }

  @override
  Future<void> cancel() async => calls.add('cancel');

  @override
  Stream<double> levels() => levelStream.stream;

  @override
  Future<void> dispose() async {}
}

/// Records what would be scheduled; never touches the notifications plugin.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({this.granted = true, this.grantOnRequest = true});

  bool granted;
  bool grantOnRequest;
  int permissionRequests = 0;
  int cancelAllCalls = 0;
  List<PlannedReminder> scheduled = const [];
  String? timezone;
  final tapController = StreamController<String>.broadcast();

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantOnRequest) granted = true;
    return granted;
  }

  @override
  Future<void> replaceAll(
    List<PlannedReminder> reminders, {
    required String timezone,
  }) async {
    scheduled = reminders;
    this.timezone = timezone;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled = const [];
  }

  @override
  Stream<String> get taps => tapController.stream;
}
