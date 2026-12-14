import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Build-time config from `--dart-define`.
///
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1 --dart-define=APP_NAME=BoloFit
///
/// APP_NAME falls back to the launcher name, which comes from the single
/// source `config/app.xcconfig` (APP_DISPLAY_NAME).
class Env {
  const Env({required this.apiBaseUrl, required this.appName});

  final String apiBaseUrl;
  final String appName;

  static const _apiBaseUrlDefine = String.fromEnvironment('API_BASE_URL');
  static const _appNameDefine = String.fromEnvironment('APP_NAME');

  /// Android emulator reaches the host via 10.0.2.2; the iOS simulator shares localhost.
  static String defaultApiBaseUrl(TargetPlatform platform) =>
      platform == TargetPlatform.android
      ? 'http://10.0.2.2:8000/api/v1'
      : 'http://localhost:8000/api/v1';

  static Future<Env> load() async {
    final info = await PackageInfo.fromPlatform();
    return Env(
      apiBaseUrl: _apiBaseUrlDefine.isNotEmpty
          ? _apiBaseUrlDefine
          : defaultApiBaseUrl(defaultTargetPlatform),
      appName: _appNameDefine.isNotEmpty ? _appNameDefine : info.appName,
    );
  }
}

/// Overridden in `main()` with the loaded [Env].
final envProvider = Provider<Env>(
  (ref) => throw UnimplementedError('envProvider must be overridden'),
);
