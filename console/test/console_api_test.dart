import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio_console/src/console_api.dart';

ConsoleApi apiFor(Map<String, Object?> routes) {
  return ConsoleApi(
    baseUrl: 'http://x',
    client: MockClient((request) async {
      final hit = routes['${request.method} ${request.url.path}'];
      if (hit is int) {
        return http.Response('', hit);
      }
      if (hit is Map<String, Object?>) {
        return http.Response(jsonEncode(hit), 200);
      }
      return http.Response('', 404);
    }),
  );
}

void main() {
  test('needsSetup reads the status flag', () async {
    expect(
      await apiFor({
        'GET /v1/console/setup/status': {'needsSetup': true},
      }).needsSetup(),
      isTrue,
    );
    expect(
      await apiFor({
        'GET /v1/console/setup/status': {'needsSetup': false},
      }).needsSetup(),
      isFalse,
    );
  });

  test('setupStart returns enrolment materials', () async {
    final materials = await apiFor({
      'POST /v1/console/setup/start': {
        'otpauthUrl': 'otpauth://x',
        'enrollToken': 'e1',
      },
    }).setupStart('token');
    expect(materials.enrollToken, 'e1');
    expect(materials.otpauthUrl, 'otpauth://x');
  });

  test('setupVerify and login return the session', () async {
    final api = apiFor({
      'POST /v1/console/setup/verify': {'session': 's1'},
      'POST /v1/console/login': {'session': 's2'},
    });
    expect(
      await api.setupVerify(enrollToken: 'e1', code: '123456'),
      's1',
    );
    expect(await api.login('123456'), 's2');
  });

  test('orgs parses entries', () async {
    final orgs = await apiFor({
      'GET /v1/console/orgs': {
        'orgs': [
          {'id': 'o1', 'name': 'Acme'},
        ],
      },
    }).orgs('s');
    expect(orgs, hasLength(1));
    expect(orgs.single.id, 'o1');
    expect(orgs.single.name, 'Acme');
  });

  test('overview parses members, events, and subscription', () async {
    final overview = await apiFor({
      'GET /v1/console/orgs/o1/overview': {
        'members': [
          {
            'memberKey': 'mk',
            'dosePercent': 42.5,
            'sessionId': 7,
            'active': true,
          },
        ],
        'events': [
          {
            'memberKey': 'mk',
            't': '2026-12-03T10:00:00Z',
            'kind': 'dose',
            'detail': '100% dose',
          },
        ],
        'subscription': {'status': 'active'},
      },
    }).overview('s', 'o1');
    expect(overview.members.single.dosePercent, 42.5);
    expect(overview.members.single.active, isTrue);
    expect(overview.events.single.kind, 'dose');
    expect(overview.subscription, 'active');
  });

  test('sessions and invites parse rows', () async {
    final api = apiFor({
      'GET /v1/console/orgs/o1/sessions': {
        'sessions': [
          {
            'sessionId': 7,
            'memberKey': 'mk',
            'startedAt': '2026-12-03T09:00:00Z',
            'gigTitle': 'Arena',
            'dosePercent': 42,
          },
        ],
      },
      'GET /v1/console/orgs/o1/invites': {
        'invites': [
          {'code': 'ABC', 'role': 'member', 'uses': 1, 'maxUses': 5},
        ],
      },
      'POST /v1/orgs/o1/invites': {'code': 'NEW'},
    });
    final sessions = await api.sessions('s', 'o1');
    expect(sessions.single.gigTitle, 'Arena');
    final invites = await api.invites('s', 'o1');
    expect(invites.single.code, 'ABC');
    expect(await api.createInvite('s', 'o1'), 'NEW');
  });

  test('createOrg returns the org', () async {
    final org = await apiFor({
      'POST /v1/orgs': {'id': 'o2', 'name': 'NewCo'},
    }).createOrg('s', 'NewCo');
    expect(org.id, 'o2');
  });

  test('status codes map to messages', () async {
    Future<String> messageFor(int status) async {
      try {
        await apiFor({'GET /v1/console/orgs': status}).orgs('s');
      } on ConsoleApiException catch (e) {
        return e.message;
      }
      return 'no-throw';
    }

    expect(await messageFor(401), contains('log in again'));
    expect(await messageFor(403), 'Bad token or code');
    expect(await messageFor(404), 'Setup required');
    expect(await messageFor(500), contains('HTTP 500'));
  });

  test('malformed JSON surfaces as a bad response', () async {
    final api = ConsoleApi(
      baseUrl: 'http://x',
      client: MockClient((_) async => http.Response('nope{', 200)),
    );
    expect(
      api.orgs('s'),
      throwsA(
        isA<ConsoleApiException>().having(
          (e) => e.message,
          'message',
          'Bad server response',
        ),
      ),
    );
  });

  test('transport failures surface as unreachable', () async {
    final api = ConsoleApi(
      baseUrl: 'http://x',
      client: MockClient((_) async => throw const SocketExceptionClosed()),
    );
    expect(
      api.orgs('s'),
      throwsA(
        isA<ConsoleApiException>().having(
          (e) => e.message,
          'message',
          'Server unreachable',
        ),
      ),
    );
  });
}

/// Marker error for the unreachable test.
class SocketExceptionClosed implements Exception {
  /// Creates the marker.
  const SocketExceptionClosed();
}
