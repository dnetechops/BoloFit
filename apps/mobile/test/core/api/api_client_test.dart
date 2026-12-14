import 'package:bolofit/core/api/api_client.dart';
import 'package:bolofit/core/api/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeAdapter adapter;
  late MemoryTokenStorage tokens;
  late int unauthorizedCalls;
  late ApiClient client;

  setUp(() {
    adapter = FakeAdapter();
    tokens = MemoryTokenStorage();
    unauthorizedCalls = 0;
    client = ApiClient(
      baseUrl: 'http://api.test/api/v1',
      tokens: tokens,
      onUnauthorized: () => unauthorizedCalls++,
      dio: Dio()..httpClientAdapter = adapter,
    );
  });

  test('uses the base URL and asks for JSON', () async {
    adapter.body = {'status': 'ok'};

    expect(await client.getJson('/health'), {'status': 'ok'});
    expect(
      adapter.lastRequest!.uri.toString(),
      'http://api.test/api/v1/health',
    );
    expect(adapter.lastRequest!.headers['Accept'], 'application/json');
  });

  test('sends the bearer token only when one is stored', () async {
    await client.getJson('/health');
    expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);

    tokens.token = 'abc';
    await client.getJson('/me');
    expect(adapter.lastRequest!.headers['Authorization'], 'Bearer abc');
  });

  test('maps 401 to UnauthorizedException and notifies', () async {
    adapter
      ..status = 401
      ..body = {'message': 'Unauthenticated.'};

    await expectLater(
      client.getJson('/me'),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(unauthorizedCalls, 1);
  });

  test('maps 422 to ValidationException with field errors', () async {
    adapter
      ..status = 422
      ..body = {
        'message': 'The email field is required.',
        'errors': {
          'email': ['The email field is required.'],
        },
      };

    final e = await client
        .postJson('/auth/login')
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(e, isA<ValidationException>());
    expect((e! as ValidationException).errors['email'], [
      'The email field is required.',
    ]);
  });

  test('maps 429 and 5xx', () async {
    adapter.status = 429;
    await expectLater(
      client.getJson('/x'),
      throwsA(isA<RateLimitedException>()),
    );

    adapter.status = 503;
    await expectLater(
      client.getJson('/x'),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'statusCode', 503),
      ),
    );
  });

  test('maps connection failures to NetworkException', () async {
    adapter.status = null;
    await expectLater(
      client.getJson('/health'),
      throwsA(isA<NetworkException>()),
    );
  });
}
