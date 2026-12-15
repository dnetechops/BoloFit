import 'package:bolofit/app/app.dart';
import 'package:bolofit/core/api/api_client.dart';
import 'package:bolofit/core/config/env.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';

void main() {
  const env = Env(apiBaseUrl: 'http://api.test/api/v1', appName: 'BoloFit');

  Widget appWith(FakeAdapter adapter) => ProviderScope(
    overrides: [
      envProvider.overrideWithValue(env),
      apiClientProvider.overrideWithValue(
        ApiClient(
          baseUrl: env.apiBaseUrl,
          tokens: MemoryTokenStorage(),
          dio: Dio()..httpClientAdapter = adapter,
        ),
      ),
    ],
    child: const App(),
  );

  testWidgets('shows "API: ok" when /health answers', (tester) async {
    final adapter = FakeAdapter(
      body: {'status': 'ok', 'app': 'BoloFit', 'version': '0.1.0'},
    );

    await tester.pumpWidget(appWith(adapter));
    await tester.pumpAndSettle();

    expect(find.text('BoloFit'), findsOneWidget);
    expect(find.text('API: ok'), findsOneWidget);
    expect(adapter.lastRequest!.path, '/health');
  });

  testWidgets('shows the error and recovers on Retry', (tester) async {
    final adapter = FakeAdapter(status: null);

    await tester.pumpWidget(appWith(adapter));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('API error: Cannot reach the server'),
      findsOneWidget,
    );

    adapter
      ..status = 200
      ..body = {'status': 'ok', 'app': 'BoloFit', 'version': '0.1.0'};
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('API: ok'), findsOneWidget);
  });
}
