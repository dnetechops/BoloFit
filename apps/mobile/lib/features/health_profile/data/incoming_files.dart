import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lab PDFs opened in the app from elsewhere ("Open with" / Share from email,
/// WhatsApp or Files). The native side (MainActivity.kt, AppDelegate.swift)
/// copies the file into the app's cache and holds it until [take] is called,
/// so a file opened before sign-in waits until the user is in.
abstract class IncomingFiles {
  /// The waiting file's path, once; null when there is none.
  Future<String?> take();

  /// Fires when a file arrives while the app is running.
  Stream<void> get arrivals;

  /// Deletes a file we won't read (e.g. the user said no to lab results).
  Future<void> discard(String path);
}

class ChannelIncomingFiles implements IncomingFiles {
  ChannelIncomingFiles() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'opened') _arrivals.add(null);
    });
  }

  static const _channel = MethodChannel('com.dneco.bolofit/incoming_file');
  final _arrivals = StreamController<void>.broadcast();

  @override
  Future<String?> take() async {
    try {
      return await _channel.invokeMethod<String>('take');
    } on MissingPluginException {
      return null; // Platforms without the native side.
    }
  }

  @override
  Stream<void> get arrivals => _arrivals.stream;

  @override
  Future<void> discard(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

/// Web has no "Open with": nothing ever arrives.
class NoIncomingFiles implements IncomingFiles {
  @override
  Future<String?> take() async => null;

  @override
  Stream<void> get arrivals => const Stream.empty();

  @override
  Future<void> discard(String path) async {}
}

final incomingFilesProvider = Provider<IncomingFiles>(
  (ref) => kIsWeb ? NoIncomingFiles() : ChannelIncomingFiles(),
);
