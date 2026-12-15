import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/gen_palette.dart';

void main() {
  test('palette.g.dart is in sync with design/brand/colors/palette.json', () {
    final json = File('../../design/brand/colors/palette.json')
        .readAsStringSync();
    final generated = File('lib/app/palette.g.dart').readAsStringSync();

    expect(
      generated,
      generatePalette(json),
      reason: 'Run: dart run tool/gen_palette.dart',
    );
  });
}
