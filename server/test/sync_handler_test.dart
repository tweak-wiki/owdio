import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/sync_access.dart';
import 'package:owdio_server/src/sync_handler.dart';
import 'package:owdio_server/src/sync_store.dart';
import 'package:test/test.dart';

import 'sync_validation_test.dart' show validPayload;

Request post(Object? body) => Request.post(
  Uri.parse('http://localhost/v1/sync'),
  body: body is String ? body : jsonEncode(body),
);

Future<AccessVerdict> allow({
  required String orgId,
  required String memberKey,
}) async => const AccessVerdict.allow();

void main() {
  group('handleSyncRequest', () {
    test('stores a valid batch and acknowledges', () async {
      final batches = <SyncBatch>[];
      final response = await handleSyncRequest(
        post(validPayload()),
        (batch) async => batches.add(batch),
        allow,
      );

      expect(response.statusCode, 200);
      expect(await response.json(), {'ok': true});
      expect(batches, hasLength(1));
      expect(batches.single.orgId, 'acme');
      expect(batches.single.sessionId, 7);
    });

    test('rejects non-POST', () async {
      final response = await handleSyncRequest(
        Request('GET', Uri.parse('http://localhost/v1/sync')),
        (_) async {},
        allow,
      );
      expect(response.statusCode, 405);
    });

    test('rejects invalid JSON and invalid payloads', () async {
      final badJson = await handleSyncRequest(
        post('{oops'),
        (_) async {},
        allow,
      );
      expect(badJson.statusCode, 400);

      final badPayload = await handleSyncRequest(
        post({...validPayload(), 'audio': <Object?>[]}),
        (_) async {},
        allow,
      );
      expect(badPayload.statusCode, 400);
      expect(await badPayload.body(), contains('audio-shaped'));
    });

    test('gate denials propagate status and reason', () async {
      Future<AccessVerdict> deny({
        required String orgId,
        required String memberKey,
      }) async => const AccessVerdict.deny(402, 'subscription lapsed');
      final batches = <SyncBatch>[];
      final response = await handleSyncRequest(
        post(validPayload()),
        (batch) async => batches.add(batch),
        deny,
      );

      expect(response.statusCode, 402);
      expect(await response.body(), 'subscription lapsed');
      expect(batches, isEmpty);
    });

    test('store outage is a 503', () async {
      Future<void> down(SyncBatch _) => throw Exception('store down');
      final response = await handleSyncRequest(
        post(validPayload()),
        down,
        allow,
      );
      expect(response.statusCode, 503);
    });
  });
}
