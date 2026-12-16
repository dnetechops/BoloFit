import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/report_parser.dart';

enum ScanSource { camera, photos }

/// The phone can't read text (web, or the OCR model failed to load).
class ScanUnavailableException implements Exception {
  const ScanUnavailableException();
}

/// Photo in, text lines out. Behind an interface so tests run without a
/// camera or the OCR model.
abstract class ReportScanner {
  /// Null when the user backs out of the camera or photo picker.
  Future<List<OcrLine>?> scan(ScanSource source);
}

/// Google ML Kit text recognition: runs on the phone, free, no network.
/// The photo is a temporary copy (image_picker never hands back the original)
/// and is deleted as soon as it's read. It is never uploaded or kept.
class MlKitReportScanner implements ReportScanner {
  MlKitReportScanner([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<OcrLine>?> scan(ScanSource source) async {
    if (kIsWeb) throw const ScanUnavailableException();
    final photo = await _picker.pickImage(
      source: source == ScanSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      // Enough for small table print; keeps OCR fast on older phones.
      maxWidth: 3000,
      maxHeight: 3000,
      requestFullMetadata: false,
    );
    if (photo == null) return null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final text = await recognizer.processImage(
        InputImage.fromFilePath(photo.path),
      );
      return [
        for (final block in text.blocks)
          for (final l in block.lines)
            OcrLine(
              l.text,
              l.boundingBox.left,
              l.boundingBox.top,
              l.boundingBox.right,
              l.boundingBox.bottom,
            ),
      ];
    } on PlatformException {
      throw const ScanUnavailableException();
    } finally {
      await recognizer.close();
      try {
        await File(photo.path).delete();
      } on FileSystemException {
        // Already gone (the OS clears its temp folder too).
      }
    }
  }
}

final reportScannerProvider = Provider<ReportScanner>(
  (ref) => MlKitReportScanner(),
);
