import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = await Env.load();
  runApp(
    ProviderScope(
      overrides: [envProvider.overrideWithValue(env)],
      child: const App(),
    ),
  );
}
