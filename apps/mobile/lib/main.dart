import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'core/observability/crash_reporting.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = await Env.load();
  // M36: scrubbed crash reports when built with SENTRY_DSN; otherwise just runs.
  await runWithCrashReporting(
    () => runApp(
      ProviderScope(
        overrides: [envProvider.overrideWithValue(env)],
        child: const App(),
      ),
    ),
  );
}
