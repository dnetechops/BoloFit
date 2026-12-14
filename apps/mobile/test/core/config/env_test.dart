import 'package:bolofit/core/config/env.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults the API to the host machine per emulator/simulator', () {
    expect(
      Env.defaultApiBaseUrl(TargetPlatform.android),
      'http://10.0.2.2:8000/api/v1',
    );
    expect(
      Env.defaultApiBaseUrl(TargetPlatform.iOS),
      'http://localhost:8000/api/v1',
    );
  });
}
