import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_store.dart';
import 'package:owdio_server/src/identity_handlers.dart';
import 'package:test/test.dart';

import 'fakes.dart';

Request postJson(Object? body) => Request.post(
  Uri.parse('http://localhost/'),
  body: body is String ? body : jsonEncode(body),
);

SessionSummary summary(String memberKey, int sessionId) => SessionSummary(
  sessionId: sessionId,
  memberKey: memberKey,
  startedAt: '2026-12-03T10:00:00Z',
  endedAt: null,
  gigTitle: null,
  dosePercent: 42,
  receivedAt: '2026-12-03T11:00:00Z',
);

void main() {
  group('handleLink', () {
    test('links a validated subject and lists member keys', () async {
      final store = FakeIdentityStore();
      Future<String?> validate({
        required String provider,
        required String idToken,
      }) async => 'sub-1';
      final first = await handleLink(
        postJson({'provider': 'google', 'idToken': 't', 'memberKey': 'm1'}),
        store,
        validate: validate,
      );
      expect(first.statusCode, 200);
      expect(await first.json(), {
        'subject': 'sub-1',
        'linkToken': 'token-sub-1',
        'memberKeys': ['m1'],
      });

      // Second device, same account: same token, both keys listed.
      final second = await handleLink(
        postJson({'provider': 'google', 'idToken': 't', 'memberKey': 'm2'}),
        store,
        validate: validate,
      );
      expect(await second.json(), {
        'subject': 'sub-1',
        'linkToken': 'token-sub-1',
        'memberKeys': ['m1', 'm2'],
      });
    });

    test('rejects bad tokens, bad bodies, and wrong methods', () async {
      final store = FakeIdentityStore();
      Future<String?> deny({
        required String provider,
        required String idToken,
      }) async => null;
      final bad = await handleLink(
        postJson({'provider': 'google', 'idToken': 't', 'memberKey': 'm1'}),
        store,
        validate: deny,
      );
      expect(bad.statusCode, 401);

      final incomplete = await handleLink(
        postJson({'provider': 'google'}),
        store,
        validate: deny,
      );
      expect(incomplete.statusCode, 400);

      final get = await handleLink(
        Request('GET', Uri.parse('http://localhost/')),
        store,
        validate: deny,
      );
      expect(get.statusCode, 405);
    });

    test('unconfigured identity maps to 501', () async {
      Future<String?> unconfigured({
        required String provider,
        required String idToken,
      }) async => throw const IdentityNotConfigured();
      final response = await handleLink(
        postJson({'provider': 'google', 'idToken': 't', 'memberKey': 'm1'}),
        FakeIdentityStore(),
        validate: unconfigured,
      );
      expect(response.statusCode, 501);
    });
  });

  group('handleUnlink', () {
    test('drops one device, keeps the other linked', () async {
      final store = FakeIdentityStore();
      await store.link(provider: 'google', subject: 'sub-1', memberKey: 'm1');
      await store.link(provider: 'google', subject: 'sub-1', memberKey: 'm2');

      final response = await handleUnlink(
        postJson({'linkToken': 'token-sub-1', 'memberKey': 'm1'}),
        store,
      );
      expect(response.statusCode, 200);
      expect(
        await store.memberKeys(provider: 'google', subject: 'sub-1'),
        ['m2'],
      );
    });

    test('rejects unknown links and bad bodies', () async {
      final store = FakeIdentityStore();
      final unknown = await handleUnlink(
        postJson({'linkToken': 'nope', 'memberKey': 'm1'}),
        store,
      );
      expect(unknown.statusCode, 404);
      final incomplete = await handleUnlink(postJson({}), store);
      expect(incomplete.statusCode, 400);
    });
  });

  group('handleHistory', () {
    test('serves summaries for every linked key', () async {
      final store = FakeIdentityStore()
        ..history = [summary('m1', 7), summary('m2', 3)];
      await store.link(provider: 'apple', subject: 'sub-9', memberKey: 'm1');
      await store.link(provider: 'apple', subject: 'sub-9', memberKey: 'm2');

      final response = await handleHistory(
        Request(
          'GET',
          Uri.parse('http://localhost/?linkToken=token-sub-9'),
        ),
        store,
      );
      expect(response.statusCode, 200);
      final body = await response.json() as Map<String, Object?>;
      final sessions = body['sessions']! as List<Object?>;
      expect(sessions, hasLength(2));
      expect(
        (sessions[0]! as Map<String, Object?>)['memberKey'],
        'm1',
      );
    });

    test('rejects missing and unknown tokens', () async {
      final store = FakeIdentityStore();
      final missing = await handleHistory(
        Request('GET', Uri.parse('http://localhost/')),
        store,
      );
      expect(missing.statusCode, 400);
      final unknown = await handleHistory(
        Request('GET', Uri.parse('http://localhost/?linkToken=nope')),
        store,
      );
      expect(unknown.statusCode, 404);
    });
  });
}
