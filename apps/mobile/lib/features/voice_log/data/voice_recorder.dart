import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// A finished recording on local disk. Delete it once uploaded.
class RecordedClip {
  const RecordedClip({required this.path, required this.duration});

  final String path;
  final Duration duration;
}

/// Microphone access, behind an interface so tests run without a device.
abstract class VoiceRecorder {
  /// Asks the OS on first use. False = denied (or no mic).
  Future<bool> requestPermission();

  /// Starts recording to a new temp file.
  Future<void> start();

  /// Stops and returns the clip, or null if nothing was recorded.
  Future<RecordedClip?> stop();

  /// Stops and deletes the clip.
  Future<void> cancel();

  /// Input level 0..1, about 10 times a second while recording.
  Stream<double> levels();

  Future<void> dispose();
}

/// AAC-LC m4a, mono, 16 kHz, 64 kbps: ~480 KB a minute, plenty for Whisper.
class RecordVoiceRecorder implements VoiceRecorder {
  RecordVoiceRecorder([AudioRecorder? recorder])
    : _recorder = recorder ?? AudioRecorder();

  static const config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    sampleRate: 16000,
    numChannels: 1,
    bitRate: 64000,
    autoGain: true,
    noiseSuppress: true,
  );

  final AudioRecorder _recorder;
  final _clock = Stopwatch();

  @override
  Future<bool> requestPermission() => _recorder.hasPermission();

  @override
  Future<void> start() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/voice-log-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(config, path: path);
    _clock
      ..reset()
      ..start();
  }

  @override
  Future<RecordedClip?> stop() async {
    _clock.stop();
    final path = await _recorder.stop();
    return path == null
        ? null
        : RecordedClip(path: path, duration: _clock.elapsed);
  }

  @override
  Future<void> cancel() async {
    _clock.stop();
    await _recorder.cancel(); // deletes the file
  }

  @override
  Stream<double> levels() => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      // dBFS: about -60 (quiet room) .. 0 (max). Map to 0..1.
      .map((a) => math.max(0, math.min(1, (a.current + 60) / 60)).toDouble());

  @override
  Future<void> dispose() => _recorder.dispose();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = RecordVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});

/// Removes a clip after upload. Audio never stays on the phone.
Future<void> deleteClip(RecordedClip clip) async {
  try {
    File(clip.path).deleteSync();
  } on FileSystemException {
    // Already gone.
  }
}
