import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/pending_log.dart';

/// Where offline logs wait (M29). App-private: not backed up to shared
/// storage, not visible to other apps.
abstract interface class PendingLogStore {
  Future<List<PendingLog>> read();
  Future<void> write(List<PendingLog> logs);

  /// Moves a just-recorded clip out of the temp folder (which the OS may
  /// clear) into app-private storage. Returns the new path.
  Future<String> keepClip(String path, String id);

  Future<void> deleteClip(String path);
}

class FilePendingLogStore implements PendingLogStore {
  Future<Directory> _dir() async {
    final dir = Directory(
      '${(await getApplicationSupportDirectory()).path}/pending_logs',
    );
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<File> _file() async => File('${(await _dir()).path}/queue.json');

  @override
  Future<List<PendingLog>> read() async {
    final f = await _file();
    if (!f.existsSync()) return [];
    try {
      final list = jsonDecode(f.readAsStringSync()) as List;
      return [
        for (final j in list) PendingLog.fromJson(j as Map<String, dynamic>),
      ];
    } on Object {
      return []; // A corrupt file: start over rather than crash the Log tab.
    }
  }

  @override
  Future<void> write(List<PendingLog> logs) async {
    final f = await _file();
    final tmp = File('${f.path}.tmp')
      ..writeAsStringSync(jsonEncode([for (final l in logs) l.toJson()]));
    tmp.renameSync(f.path);
  }

  @override
  Future<String> keepClip(String path, String id) async {
    final target = '${(await _dir()).path}/$id.m4a';
    try {
      return File(path).renameSync(target).path;
    } on FileSystemException {
      // Different volume: copy, then delete the original.
      File(path)
        ..copySync(target)
        ..deleteSync();
      return target;
    }
  }

  @override
  Future<void> deleteClip(String path) async {
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // Already gone.
    }
  }
}

/// The web demo build has no app file system: the queue lives in memory there.
class InMemoryPendingLogStore implements PendingLogStore {
  var _logs = <PendingLog>[];

  @override
  Future<List<PendingLog>> read() async => [..._logs];

  @override
  Future<void> write(List<PendingLog> logs) async => _logs = [...logs];

  @override
  Future<String> keepClip(String path, String id) async => path;

  @override
  Future<void> deleteClip(String path) async {}
}

final pendingLogStoreProvider = Provider<PendingLogStore>(
  (ref) => kIsWeb ? InMemoryPendingLogStore() : FilePendingLogStore(),
);
