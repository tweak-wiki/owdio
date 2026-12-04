import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio/src/core/identity/identity_client.dart';

/// Scriptable [IdentityClient] for view tests.
class FakeIdentityClient extends IdentityClient {
  /// Creates a fake that never touches the network.
  FakeIdentityClient() : super();

  /// Token returned by [link].
  String linkTokenToReturn = 'tok-1';

  /// Error thrown by [link], if any.
  IdentityException? linkError;

  /// Sessions returned by [history].
  List<LinkedSession> historyToReturn = [];

  /// Unlink calls so far.
  int unlinkCalls = 0;

  @override
  Future<({String subject, String linkToken, List<String> memberKeys})> link({
    required String provider,
    required String idToken,
    required String memberKey,
  }) async {
    if (linkError != null) {
      throw linkError!;
    }
    return (
      subject: 'sub-1',
      linkToken: linkTokenToReturn,
      memberKeys: [memberKey],
    );
  }

  @override
  Future<void> unlink({
    required String linkToken,
    required String memberKey,
  }) async {
    unlinkCalls++;
  }

  @override
  Future<List<LinkedSession>> history({required String linkToken}) async =>
      historyToReturn;
}

IdentityClient clientFor(Map<String, Object?> routes) => IdentityClient(
  baseUrl: 'http://x',
  client: MockClient((request) async {
    final hit = routes['${request.method} ${request.url.path}'];
    if (hit is int) {
      return http.Response('', hit);
    }
    return http.Response(jsonEncode(hit), 200);
  }),
);

void main() {
  test('link returns subject, token, and member keys', () async {
    final linked = await clientFor({
      'POST /v1/identities/link': {
        'subject': 'sub-1',
        'linkToken': 'tok-1',
        'memberKeys': ['m1', 'm2'],
      },
    }).link(provider: 'google', idToken: 't', memberKey: 'm1');
    expect(linked.subject, 'sub-1');
    expect(linked.linkToken, 'tok-1');
    expect(linked.memberKeys, ['m1', 'm2']);
  });

  test('link maps 401 and 501 to messages', () async {
    Future<String> messageFor(int status) async {
      try {
        await clientFor({'POST /v1/identities/link': status}).link(
          provider: 'google',
          idToken: 't',
          memberKey: 'm1',
        );
      } on IdentityException catch (e) {
        return e.message;
      }
      return 'no-throw';
    }

    expect(await messageFor(401), contains('expired'));
    expect(await messageFor(501), contains('not set up'));
  });

  test('unlink posts token and key', () async {
    var posted = false;
    final client = IdentityClient(
      baseUrl: 'http://x',
      client: MockClient((request) async {
        posted =
            request.url.path == '/v1/identities/unlink' &&
            (jsonDecode(request.body) as Map<String, Object?>)['memberKey'] ==
                'm1';
        return http.Response(jsonEncode({'unlinked': true}), 200);
      }),
    );
    await client.unlink(linkToken: 'tok-1', memberKey: 'm1');
    expect(posted, isTrue);
  });

  test('history parses linked sessions', () async {
    final sessions = await clientFor({
      'GET /v1/identities/history': {
        'sessions': [
          {
            'sessionId': 7,
            'memberKey': 'm2',
            'startedAt': '2026-12-03T10:00:00Z',
            'endedAt': '2026-12-03T11:00:00Z',
            'gigTitle': 'Arena',
            'dosePercent': 64.5,
          },
        ],
      },
    }).history(linkToken: 'tok-1');
    expect(sessions, hasLength(1));
    expect(sessions.single.gigTitle, 'Arena');
    expect(sessions.single.dosePercent, 64.5);
  });

  test('transport failures surface as unreachable', () async {
    final client = IdentityClient(
      baseUrl: 'http://x',
      client: MockClient((_) async => throw Exception('down')),
    );
    expect(
      client.history(linkToken: 't'),
      throwsA(
        isA<IdentityException>().having(
          (e) => e.message,
          'message',
          'Sync server unreachable',
        ),
      ),
    );
  });
}
