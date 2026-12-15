import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// The phone's share sheet and browser. Tests use a fake (see `pumpApp`).
abstract class DeviceActions {
  /// Opens the share sheet with [json] as a file named [fileName].
  Future<void> shareJson(String fileName, String json);

  /// Opens [url] in the browser. False if nothing could open it.
  Future<bool> openUrl(Uri url);
}

class PluginDeviceActions implements DeviceActions {
  const PluginDeviceActions();

  @override
  Future<void> shareJson(String fileName, String json) =>
      SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(json),
              mimeType: 'application/json',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
        ),
      );

  @override
  Future<bool> openUrl(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);
}

final deviceActionsProvider = Provider<DeviceActions>(
  (ref) => const PluginDeviceActions(),
);
