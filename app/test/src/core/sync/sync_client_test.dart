import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio/src/core/sync/sync_client.dart';

/// Scriptable [SyncClient] shared with teams/detail widget tests.
class FakeSyncClient {
  /// Uploaded payloads.
  final List<Map<String, Object?>> uploaded = [];

  /// Result returned per upload.
  SyncResult result = const SyncResult.ok();

  Future<SyncResult> upload(Map<String, Object?> payload) async {
    uploaded.add(payload);
    return result;
  }
}

void main() {
  test('upload posts JSON to /v1/sync', () async {
    Uri? url;
    Map<String, String>? headers;
    Object? body;
    final client = HttpSyncClient(
      baseUrl: 'https://sync.example',
      client: MockClient((request) async {
        url = request.url;
        headers = request.headers;
        body = jsonDecode(request.body);
        return http.Response('{"ok":true}', 200);
      }),
    );

    final result = await client.upload({
      'schema': 'owdio.sync/v1',
    });

    expect(result.uploaded, isTrue);
    expect(result.statusCode, 200);
    expect(result.error, isNull);
    expect(url.toString(), 'https://sync.example/v1/sync');
    expect(headers!['content-type'], 'application/json');
    expect(body, {'schema': 'owdio.sync/v1'});
  });

  test('rejection and outage surface readable errors', () async {
    final rejected = HttpSyncClient(
      client: MockClient((_) async => http.Response('bad org', 400)),
    );
    final rejection = await rejected.upload({});
    expect(rejection.uploaded, isFalse);
    expect(rejection.error, contains('bad org'));

    final down = HttpSyncClient(
      client: MockClient((_) async => http.Response('x', 503)),
    );
    expect((await down.upload({})).error, contains('503'));
  });

  test('transport failure is unreachable, not a throw', () async {
    final client = HttpSyncClient(
      client: MockClient((_) async => throw http.ClientException('dns')),
    );
    final result = await client.upload({});
    expect(result.uploaded, isFalse);
    expect(result.error, 'Sync server unreachable');
  });

  test('402 maps to a lapsed result', () async {
    final client = HttpSyncClient(
      client: MockClient((_) async => http.Response('lapsed', 402)),
    );
    final result = await client.upload({});
    expect(result.uploaded, isFalse);
    expect(result.lapsed, isTrue);
    expect(result.error, contains('Local metering is unaffected'));
  });

  test('fake records uploads for widget tests', () async {
    final fake = FakeSyncClient();
    final result = await fake.upload({'a': 1});
    expect(result.uploaded, isTrue);
    expect(fake.uploaded, [
      {'a': 1},
    ]);
  });
}
