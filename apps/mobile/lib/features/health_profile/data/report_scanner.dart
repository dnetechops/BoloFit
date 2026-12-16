import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_lines.dart';
import '../domain/report_parser.dart';

enum ScanSource { camera, photos, pdf }

/// Asks the user for a PDF's password. [wrong] is true after a failed try.
/// Null = the user cancelled.
typedef PasswordPrompt = Future<String?> Function({required bool wrong});

/// The phone can't read text (web, or the OCR model failed to load).
class ScanUnavailableException implements Exception {
  const ScanUnavailableException();
}

/// The file isn't a PDF we can open (damaged, or not really a PDF).
class UnreadablePdfException implements Exception {
  const UnreadablePdfException();
}

/// Photo or PDF in, text lines out. Behind an interface so tests run without
/// a camera, a file picker or the OCR model.
abstract class ReportScanner {
  /// Null when the user backs out (camera, picker or password prompt).
  Future<List<OcrLine>?> scan(ScanSource source, {PasswordPrompt? askPassword});

  /// A PDF the app was handed ("Open with" / Share). Deletes it after reading.
  /// Null when the user cancels the password prompt.
  Future<List<OcrLine>?> readPdf(String path, {PasswordPrompt? askPassword});
}

/// Everything runs on the phone, free, no network:
/// - photos: Google ML Kit text recognition;
/// - PDFs: the text the lab's software put in the file (PDFium via pdfrx),
///   or ML Kit on the rendered pages when the PDF is only a scanned image.
/// The photo or PDF is a temporary copy and is deleted as soon as it's read.
/// It is never uploaded or kept.
class MlKitReportScanner implements ReportScanner {
  MlKitReportScanner([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Enough for a long report; keeps a phone from rendering a 200-page file.
  static const maxPages = 10;

  /// Rendered width for OCR of scanned PDFs (about 240 dpi on A4).
  static const _renderWidth = 2000.0;

  @override
  Future<List<OcrLine>?> scan(
    ScanSource source, {
    PasswordPrompt? askPassword,
  }) async {
    if (kIsWeb) throw const ScanUnavailableException();
    if (source == ScanSource.pdf) return _scanPdf(askPassword);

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
    try {
      return await _ocr(photo.path);
    } finally {
      await _delete(photo.path);
    }
  }

  Future<List<OcrLine>?> _scanPdf(PasswordPrompt? askPassword) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    final path = picked?.path;
    if (path == null) return null;
    try {
      return await _readPdf(path, askPassword);
    } finally {
      // Mobile pickers hand back a copy in the app's cache: delete it.
      if (Platform.isAndroid || Platform.isIOS) {
        await _delete(path);
        await FilePicker.clearTemporaryFiles();
      }
    }
  }

  @override
  Future<List<OcrLine>?> readPdf(
    String path, {
    PasswordPrompt? askPassword,
  }) async {
    if (kIsWeb) throw const ScanUnavailableException();
    try {
      return await _readPdf(path, askPassword);
    } finally {
      await _delete(path); // Our own copy of the shared file.
    }
  }

  Future<List<OcrLine>?> _readPdf(
    String path,
    PasswordPrompt? askPassword,
  ) async {
    await pdfrxFlutterInitialize();
    var asked = 0;
    final PdfDocument doc;
    try {
      doc = await PdfDocument.openFile(
        path,
        passwordProvider: () =>
            askPassword?.call(wrong: asked++ > 0) ?? Future.value(),
      );
    } on PdfPasswordException {
      return null; // The user cancelled the password prompt.
    } on PdfException {
      throw const UnreadablePdfException();
    }
    try {
      final pages = doc.pages.take(maxPages).toList();
      final text = <PdfPageWords>[
        for (final p in pages)
          PdfPageWords(p.height, [
            for (final f in (await p.loadStructuredText()).fragments)
              PdfWord(
                f.text,
                f.bounds.left,
                f.bounds.top,
                f.bounds.right,
                f.bounds.bottom,
              ),
          ]),
      ];
      final lines = linesFromPdf(text);
      // No text layer: a scanned report saved as PDF. Read it like a photo.
      return lines.isNotEmpty ? lines : await _ocrPages(pages);
    } finally {
      await doc.dispose();
    }
  }

  /// Renders each page and runs OCR on it, stacking pages top to bottom.
  Future<List<OcrLine>> _ocrPages(List<PdfPage> pages) async {
    final dir = await getTemporaryDirectory();
    final lines = <OcrLine>[];
    var offset = 0.0;
    for (final (i, page) in pages.indexed) {
      final scale = _renderWidth / page.width;
      final w = _renderWidth.round();
      final h = (page.height * scale).round();
      final rendered = await page.render(
        width: w,
        height: h,
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble(),
        backgroundColor: 0xffffffff,
      );
      if (rendered == null) continue;
      final file = File('${dir.path}/report-page-$i.png');
      try {
        final image = await rendered.createImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (png == null) continue;
        await file.writeAsBytes(png.buffer.asUint8List(), flush: true);
        for (final l in await _ocr(file.path)) {
          lines.add(
            OcrLine(l.text, l.left, l.top + offset, l.right, l.bottom + offset),
          );
        }
      } finally {
        rendered.dispose();
        await _delete(file.path);
      }
      offset += h + 100;
    }
    return lines;
  }

  Future<List<OcrLine>> _ocr(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final text = await recognizer.processImage(InputImage.fromFilePath(path));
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
    }
  }

  Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone (the OS clears its temp folder too).
    }
  }
}

final reportScannerProvider = Provider<ReportScanner>(
  (ref) => MlKitReportScanner(),
);
