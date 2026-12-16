/// PDF reports, the pure part: words with their boxes in, OCR-style lines out.
///
/// A PDF that was made by the lab's software (most emailed reports) already
/// holds its text, so we read it directly instead of running OCR: exact
/// digits, no camera. The words then go through the same row and parse logic
/// as a photo ([rowsFromLines], [parseReport]).
library;

import 'dart:math' as math;

import 'report_parser.dart';

/// One word as the PDF stores it, in PDF points (y grows UP from the bottom).
class PdfWord {
  const PdfWord(this.text, this.left, this.top, this.right, this.bottom);

  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get height => math.max(1, top - bottom);
  double get centerY => (top + bottom) / 2;
}

/// The words of one page, in the order the PDF stores them.
class PdfPageWords {
  const PdfPageWords(this.height, this.words);

  final double height;
  final List<PdfWord> words;
}

/// Words -> lines, in top-down coordinates like a photo's OCR.
///
/// Words on the same baseline with a normal space between them join into one
/// line ("Vitamin D (25-OH)"). A wide gap is a new table column, so it starts
/// a new line; [rowsFromLines] later puts the columns back on one row.
/// Pages are stacked with a gap so rows never merge across pages.
List<OcrLine> linesFromPdf(List<PdfPageWords> pages) {
  final lines = <OcrLine>[];
  var offset = 0.0;
  for (final page in pages) {
    final words = [
      for (final w in page.words)
        if (w.text.trim().isNotEmpty) w,
    ];
    final h = page.height;
    var text = StringBuffer();
    PdfWord? first;
    PdfWord? last;
    void flush() {
      if (first == null) return;
      final f = first!;
      final l = last!;
      lines.add(
        OcrLine(
          text.toString(),
          f.left,
          offset + h - math.max(f.top, l.top),
          l.right,
          offset + h - math.min(f.bottom, l.bottom),
        ),
      );
      text = StringBuffer();
      first = null;
    }

    for (final w in words) {
      final prev = last;
      final sameLine =
          prev != null &&
          first != null &&
          (w.centerY - prev.centerY).abs() <=
              math.min(w.height, prev.height) / 2 &&
          w.left >= prev.left &&
          w.left - prev.right <= 1.2 * math.max(w.height, prev.height);
      if (!sameLine) flush();
      if (first == null) {
        first = w;
      } else {
        text.write(' ');
      }
      text.write(w.text.trim());
      last = w;
    }
    flush();
    last = null;
    offset += h + 100;
  }
  return lines;
}
