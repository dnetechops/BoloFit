import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/token_storage.dart';
import '../../../core/config/env.dart';
import 'health_source.dart';
import 'health_sync_repository.dart';
import 'health_sync_runner.dart';
import 'health_sync_store.dart';

/// Unique name of the periodic job. iOS: must match
/// BGTaskSchedulerPermittedIdentifiers in Info.plist and AppDelegate.swift.
const backgroundSyncTask = 'com.dneco.bolofit.health-sync';

/// How often we ask the OS to run it. Android runs it about that often
/// (Doze can stretch it); iOS decides on its own, usually a few times a day.
const backgroundSyncEvery = Duration(hours: 1);

/// Skip a background run when the app synced this recently.
const backgroundMinGap = Duration(minutes: 30);

/// Schedules the background job. Tests use a fake.
abstract interface class BackgroundSync {
  /// Idempotent: keeps an existing schedule.
  Future<void> enable();

  /// Sign-out or disconnect: the next person on this phone gets nothing.
  Future<void> disable();
}

class WorkmanagerBackgroundSync implements BackgroundSync {
  Future<void>? _init;

  Future<void> _ready() =>
      _init ??= Workmanager().initialize(healthSyncDispatcher);

  @override
  Future<void> enable() async {
    await _ready();
    await Workmanager().registerPeriodicTask(
      backgroundSyncTask,
      backgroundSyncTask,
      frequency: backgroundSyncEvery,
      initialDelay: backgroundSyncEvery,
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  @override
  Future<void> disable() async {
    await _ready();
    await Workmanager().cancelByUniqueName(backgroundSyncTask);
  }
}

class NoBackgroundSync implements BackgroundSync {
  @override
  Future<void> enable() async {}
  @override
  Future<void> disable() async {}
}

final backgroundSyncProvider = Provider<BackgroundSync>(
  (ref) => kIsWeb ? NoBackgroundSync() : WorkmanagerBackgroundSync(),
);

/// Entry point the OS wakes in a background isolate.
@pragma('vm:entry-point')
void healthSyncDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final env = await Env.load();
      final session = SecureSessionStorage();
      await runBackgroundHealthSync(
        session: session,
        source: PluginHealthSource(),
        store: SecureHealthSyncStore(),
        repoFor: (tokens) => HealthSyncRepository(
          ApiClient(baseUrl: env.apiBaseUrl, tokens: tokens, dio: Dio()),
        ),
      );
    } on Object catch (e) {
      // Never log health values; the error type is enough.
      debugPrint('background health sync: ${e.runtimeType}');
    }
    // Always "done": a failed run waits for the next slot, no retry storm.
    return true;
  });
}

/// Why a background run stopped (tests read it).
enum BackgroundOutcome {
  signedOut,
  notConnected,
  tooSoon,
  unavailable,
  noBackgroundAccess,
  synced,
}

/// One background run. Pure apart from what is passed in.
Future<BackgroundOutcome> runBackgroundHealthSync({
  required SessionStorage session,
  required HealthSource source,
  required HealthSyncStore store,
  required HealthSyncRepository Function(TokenStorage) repoFor,
  DateTime Function() now = DateTime.now,
}) async {
  final token = await session.read();
  final userJson = await session.readUserJson();
  if (token == null || userJson == null) return BackgroundOutcome.signedOut;
  final userId = (jsonDecode(userJson) as Map<String, dynamic>)['id'] as int;

  final mark = await store.read(userId);
  if (!mark.connected) return BackgroundOutcome.notConnected;
  final at = now();
  final last = mark.lastSync;
  if (last != null && at.difference(last) < backgroundMinGap) {
    return BackgroundOutcome.tooSoon;
  }
  if (await source.availability() != HealthAvailability.available) {
    return BackgroundOutcome.unavailable;
  }
  if (!await source.canReadInBackground()) {
    return BackgroundOutcome.noBackgroundAccess;
  }

  await HealthSyncRunner(
    source: source,
    repo: repoFor(session),
    store: store,
  ).run(userId: userId, now: at, last: last, vitals: mark.vitals);
  return BackgroundOutcome.synced;
}
