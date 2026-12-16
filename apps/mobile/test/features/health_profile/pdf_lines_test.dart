import 'package:bolofit/features/health_profile/domain/health_profile.dart';
import 'package:bolofit/features/health_profile/domain/pdf_lines.dart';
import 'package:bolofit/features/health_profile/domain/report_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Words laid out like a lab PDF (A4, y up), as PDFium returns them:
/// one fragment per word, spaces as their own fragments.
PdfPageWords _page(List<(double y, List<(double x, String text)>)> rows) {
  final words = <PdfWord>[];
  for (final (y, cells) in rows) {
    for (final (x, text) in cells) {
      var left = x;
      for (final w in text.split(' ')) {
        final right = left + w.length * 5.5;
        words.add(PdfWord(w, left, y + 9, right, y));
        words.add(PdfWord(' ', right, y + 9, right + 3, y));
        left = right + 3;
      }
    }
  }
  return PdfPageWords(842, words);
}

const _catalog = [
  Biomarker(
    key: 'vitamin_d',
    name: 'Vitamin D (25-OH)',
    group: 'vitamins',
    standardUnit: 'ng/mL',
    units: ['ng/mL', 'nmol/L'],
  ),
  Biomarker(
    key: 'tsh',
    name: 'TSH',
    group: 'thyroid',
    standardUnit: 'µIU/mL',
    units: ['µIU/mL'],
  ),
];

void main() {
  test('words join into cells; wide gaps split columns', () {
    final lines = linesFromPdf([
      _page([
        (
          700,
          [
            (40, 'Vitamin D (25-OH)'),
            (240, '21.4'),
            (320, 'ng/mL'),
            (400, '30 - 100'),
          ],
        ),
      ]),
    ]);
    expect(lines.map((l) => l.text), [
      'Vitamin D (25-OH)',
      '21.4',
      'ng/mL',
      '30 - 100',
    ]);
    // Top-down like a photo: y 700 from the bottom is 133 from the top.
    expect(lines.first.top, closeTo(842 - 709, 0.01));
  });

  test('pages stack in order and never share a row', () {
    final lines = linesFromPdf([
      _page([
        (100, [(40, 'end of page one')]),
      ]),
      _page([
        (800, [(40, 'top of page two')]),
      ]),
    ]);
    final rows = rowsFromLines(lines);
    expect(rows, ['end of page one', 'top of page two']);
  });

  test('a PDF report parses like a photo, across pages', () {
    final lines = linesFromPdf([
      _page([
        (
          780,
          [(40, 'City Diagnostics'), (330, 'Collected On: 12/12/2026 08:10')],
        ),
        (
          700,
          [
            (40, 'Vitamin D (25-OH)'),
            (240, '21.4'),
            (320, 'ng/mL'),
            (400, '30 - 100'),
          ],
        ),
      ]),
      _page([
        (
          750,
          [(40, 'TSH'), (240, '2.1'), (320, 'uIU/mL'), (400, '0.27 - 4.2')],
        ),
      ]),
    ]);
    final scan = parseReport(
      rowsFromLines(lines),
      _catalog,
      today: DateTime(2026, 12, 16),
    );
    expect(scan.takenOn, '2026-12-12');
    final d = scan.values.firstWhere((v) => v.marker == 'vitamin_d');
    expect((d.value, d.unit, d.refLow, d.refHigh), (21.4, 'ng/mL', 30, 100));
    final t = scan.values.firstWhere((v) => v.marker == 'tsh');
    expect((t.value, t.unit, t.refLow, t.refHigh), (2.1, 'µIU/mL', 0.27, 4.2));
  });

  test('an image-only PDF has no lines (the scanner then uses OCR)', () {
    expect(linesFromPdf([const PdfPageWords(842, [])]), isEmpty);
  });
}
