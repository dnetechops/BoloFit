import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bolofit/core/auth/token_storage.dart';
import 'package:bolofit/features/account/data/device_actions.dart';
import 'package:bolofit/features/health_profile/data/incoming_files.dart';
import 'package:bolofit/features/health_profile/data/report_scanner.dart';
import 'package:bolofit/features/health_profile/domain/report_parser.dart';
import 'package:bolofit/features/health_sync/data/background_sync.dart';
import 'package:bolofit/features/health_sync/data/health_source.dart';
import 'package:bolofit/features/health_sync/data/health_sync_store.dart';
import 'package:bolofit/features/health_sync/domain/health_records.dart';
import 'package:bolofit/features/schedule/data/reminder_scheduler.dart';
import 'package:bolofit/features/schedule/domain/reminder_plan.dart';
import 'package:bolofit/features/voice_log/data/pending_log_store.dart';
import 'package:bolofit/features/voice_log/data/voice_recorder.dart';
import 'package:bolofit/features/voice_log/domain/pending_log.dart';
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

  /// True: every request fails as if the phone had no network.
  bool offline = false;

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
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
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

/// GET /dashboard/today body (`Dashboard` in openapi.yaml). Empty day by default.
Map<String, dynamic> dashboardJson({
  int? steps,
  int stepGoal = 8000,
  num? activeKcal,
  num kcalIn = 0,
  bool kcalIncomplete = false,
  int waterMl = 0,
  Map<String, dynamic>? sleep,
  List<Map<String, dynamic>> mealsBySlot = const [],
  List<Map<String, dynamic>> exercises = const [],
  Map<String, dynamic>? nextReminder,
  String? healthSyncedAt,
  List<Map<String, dynamic>> water = const [],
  List<Map<String, dynamic>> nutrients = const [],
  List<Map<String, dynamic>> macros = const [],
  Map<String, dynamic> heart = const {},
}) => {
  'date': '2026-12-15',
  'timezone': 'Asia/Kolkata',
  'steps': steps,
  'step_goal': stepGoal,
  'active_kcal': activeKcal,
  'kcal_in': kcalIn,
  'kcal_incomplete': kcalIncomplete,
  'water_ml': waterMl,
  'water_goal_ml': 2500,
  'sleep': sleep,
  'meals_by_slot': mealsBySlot,
  'exercises': exercises,
  'next_reminder': nextReminder,
  'health_synced_at': healthSyncedAt,
  'water': water,
  'nutrients': nutrients,
  'macros': macros,
  'distance_km': null,
  'floors': null,
  'resting_hr': null,
  'avg_hr': null,
  'hrv_ms': null,
  'hrv_method': null,
  ...heart,
};

/// One `NutrientTotals` row.
Map<String, dynamic> nutrientJson(
  String key,
  String name,
  String unit,
  num amount, {
  int counted = 1,
  int total = 1,
}) => {
  'key': key,
  'name': name,
  'unit': unit,
  'amount': amount,
  'foods_counted': counted,
  'foods_total': total,
};

/// Stands in for HealthKit / Health Connect. Records reads; returns canned data.
class FakeHealthSource implements HealthSource {
  FakeHealthSource({
    this.availabilityResult = HealthAvailability.available,
    this.grant = true,
    this.access,
  });

  HealthAvailability availabilityResult;
  bool grant;
  bool? access;
  final calls = <String>[];
  List<DailyMetric> metrics = const [];
  List<WorkoutRecord> workoutRecords = const [];
  List<SleepSample> sleepSamples = const [];
  List<BodyDay> bodyDays = const [];
  List<VitalSample> vitalSamples = const [];
  final windows = <(DateTime, DateTime)>[];

  @override
  HealthSourceId get source => 'healthkit';

  @override
  String get displayName => 'Apple Health';

  @override
  Future<HealthAvailability> availability() async => availabilityResult;

  @override
  Future<void> openInstall() async => calls.add('install');

  @override
  Future<bool> requestAccess() async {
    calls.add('request');
    return grant;
  }

  @override
  Future<bool?> hasAccess() async => access;

  @override
  Future<List<DailyMetric>> dailyMetrics(DateTime from, DateTime to) async {
    windows.add((from, to));
    return metrics;
  }

  @override
  Future<List<WorkoutRecord>> workouts(DateTime from, DateTime to) async =>
      workoutRecords;

  @override
  Future<List<SleepSample>> sleep(DateTime from, DateTime to) async =>
      sleepSamples;

  @override
  Future<List<BodyDay>> body(DateTime from, DateTime to) async => bodyDays;

  @override
  Future<bool> requestVitalsAccess() async {
    calls.add('request-vitals');
    return grant;
  }

  /// Android "read in the background": what the user answers.
  bool backgroundGrant = true;

  @override
  Future<bool> requestBackgroundAccess() async {
    calls.add('request-background');
    return backgroundGrant;
  }

  @override
  Future<bool> canReadInBackground() async => backgroundGrant;

  @override
  Future<List<VitalSample>> vitals(DateTime from, DateTime to) async {
    calls.add('read-vitals');
    return vitalSamples;
  }
}

class MemoryHealthSyncStore implements HealthSyncStore {
  MemoryHealthSyncStore([Map<int, HealthSyncMark>? marks])
    : marks = marks ?? {};

  final Map<int, HealthSyncMark> marks;

  @override
  Future<HealthSyncMark> read(int userId) async =>
      marks[userId] ?? const HealthSyncMark(connected: false);

  @override
  Future<void> write(int userId, HealthSyncMark mark) async =>
      marks[userId] = mark;
}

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

/// Stands in for the camera + on-device OCR. Returns [lines] (null = the
/// user backed out); throws [error] when set. Records each source asked for.
class FakeReportScanner implements ReportScanner {
  FakeReportScanner({this.lines = const [], this.error, this.password});

  List<OcrLine>? lines;
  Object? error;
  final sources = <ScanSource>[];

  /// Set to make the "PDF" locked: asks until this is typed or the user
  /// cancels, like PDFium does.
  String? password;
  final typed = <String>[];

  @override
  Future<List<OcrLine>?> scan(
    ScanSource source, {
    PasswordPrompt? askPassword,
  }) async {
    sources.add(source);
    if (error case final e?) throw e;
    if (password != null) {
      for (var wrong = false; ; wrong = true) {
        final p = await askPassword?.call(wrong: wrong);
        if (p == null) return null;
        typed.add(p);
        if (p == password) break;
      }
    }
    return lines;
  }

  /// PDFs handed to the app ("Open with" / Share).
  final readPaths = <String>[];

  @override
  Future<List<OcrLine>?> readPdf(String path, {PasswordPrompt? askPassword}) {
    readPaths.add(path);
    return scan(ScanSource.pdf, askPassword: askPassword);
  }
}

/// Stands in for the native "Open with" bridge.
class FakeIncomingFiles implements IncomingFiles {
  FakeIncomingFiles({this.waiting});

  /// The file the native side is holding.
  String? waiting;
  final discarded = <String>[];
  final _arrivals = StreamController<void>.broadcast();

  /// A file arrives while the app is open.
  void arrive(String path) {
    waiting = path;
    _arrivals.add(null);
  }

  @override
  Future<String?> take() async {
    final p = waiting;
    waiting = null;
    return p;
  }

  @override
  Stream<void> get arrivals => _arrivals.stream;

  @override
  Future<void> discard(String path) async => discarded.add(path);
}

/// Report rows as OCR lines, one per row, 30 px apart.
List<OcrLine> ocrRows(List<String> rows) => [
  for (final (i, r) in rows.indexed)
    OcrLine(r, 10, i * 30.0, 600, i * 30.0 + 20),
];

/// Stands in for the share sheet and browser. Records what was shared/opened.
class FakeDeviceActions implements DeviceActions {
  final shared = <(String, String)>[];
  final opened = <Uri>[];
  bool canOpen = true;

  @override
  Future<void> shareJson(String fileName, String json) async =>
      shared.add((fileName, json));

  @override
  Future<bool> openUrl(Uri url) async {
    opened.add(url);
    return canOpen;
  }
}

/// GET /weeks/{date} body (`Week` in openapi.yaml). Mon 14 – Sun 20 Dec 2026,
/// today Tuesday, nothing logged unless [days] overrides a day by index.
Map<String, dynamic> weekJson({
  String start = '2026-12-14',
  bool isCurrent = true,
  Map<int, Map<String, dynamic>> days = const {},
  Map<String, dynamic>? averages,
  List<Map<String, dynamic>> nutrientAverages = const [],
  List<Map<String, dynamic>> macroAverages = const [],
}) {
  final s = DateTime.utc(
    int.parse(start.substring(0, 4)),
    int.parse(start.substring(5, 7)),
    int.parse(start.substring(8, 10)),
  );
  String ymd(DateTime d) => d.toIso8601String().substring(0, 10);
  return {
    'start': start,
    'end': ymd(s.add(const Duration(days: 6))),
    'timezone': 'Asia/Kolkata',
    'is_current': isCurrent,
    'water_goal_ml': 2500,
    'step_goal': 8000,
    'days': [
      for (var i = 0; i < 7; i++)
        {
          'date': ymd(s.add(Duration(days: i))),
          'future': isCurrent && i > 1,
          'kcal_in': 0,
          'kcal_incomplete': false,
          'meals': 0,
          'water_ml': 0,
          'exercise_min': 0,
          'sleep_hours': null,
          'steps': null,
          'active_kcal': null,
          ...?days[i],
        },
    ],
    'averages':
        averages ??
        {
          'kcal_in': null,
          'water_ml': null,
          'steps': null,
          'sleep_hours': null,
          'exercise_min': null,
        },
    'nutrient_averages': nutrientAverages,
    'macro_averages': macroAverages,
  };
}

/// Records enable/disable instead of touching the OS scheduler.
class FakeBackgroundSync implements BackgroundSync {
  final calls = <String>[];
  bool get enabled => calls.isNotEmpty && calls.last == 'enable';

  @override
  Future<void> enable() async => calls.add('enable');

  @override
  Future<void> disable() async => calls.add('disable');
}

/// Offline logs in memory. Clips stay where the recorder put them; deleting
/// one deletes the file, so tests can check audio never lingers.
class MemoryPendingLogStore implements PendingLogStore {
  MemoryPendingLogStore([List<PendingLog>? logs]) : logs = [...?logs];

  List<PendingLog> logs;
  final kept = <String>[];
  final deleted = <String>[];

  @override
  Future<List<PendingLog>> read() async => [...logs];

  @override
  Future<void> write(List<PendingLog> logs) async => this.logs = [...logs];

  @override
  Future<String> keepClip(String path, String id) async {
    kept.add(path);
    return path;
  }

  @override
  Future<void> deleteClip(String path) async {
    deleted.add(path);
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  }
}
