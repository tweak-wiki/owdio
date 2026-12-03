import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';
import 'package:otp/otp.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';
import 'package:owdio_server/src/org_store.dart';
import 'package:test/test.dart';

import 'fakes.dart';

Request post(Object? body, [Map<String, Object>? headers]) => Request.post(
  Uri.parse('http://localhost/'),
  headers: headers,
  body: body is String ? body : jsonEncode(body),
);

Request authed(Object? body, String session) => post(
  body,
  {'authorization': 'Bearer $session'},
);

String codeAt(String secret, DateTime at) => OTP.generateTOTPCodeString(
  secret,
  at.millisecondsSinceEpoch,
  algorithm: Algorithm.SHA1,
  isGoogle: true,
);

void main() {
  group('setup flow', () {
    test('status reports pending setup', () async {
      final response = await handleSetupStatus(
        Request('GET', Uri.parse('http://localhost/')),
        FakeConsoleStore(),
      );
      expect(await response.json(), {'needsSetup': true});
    });

    test('start rejects bad tokens', () async {
      final store = FakeConsoleStore();
      await store.ensureSetupToken();
      final response = await handleSetupStart(
        post({'setupToken': 'WRONG'}),
        store,
      );
      expect(response.statusCode, 403);
    });

    test('verify mints a session on the right code', () async {
      final store = FakeConsoleStore();
      final token = await store.ensureSetupToken();
      final start = await handleSetupStart(
        post({'setupToken': token}),
        store,
      );
      expect(start.statusCode, 200);
      final materials = await start.json() as Map<String, Object?>;
      expect(materials['otpauthUrl'], contains('otpauth://'));

      final verify = await handleSetupVerify(
        post({'enrollToken': materials['enrollToken'], 'code': '000000'}),
        store,
      );
      expect(verify.statusCode, 403);

      final now = DateTime.now().toUtc();
      final good = await handleSetupVerify(
        post({
          'enrollToken': materials['enrollToken'],
          'code': codeAt('JBSWY3DPEHPK3PXP', now),
        }),
        store,
      );
      expect(good.statusCode, 200);
      expect(await store.needsSetup(), isFalse);

      final replay = await handleSetupVerify(
        post({
          'enrollToken': materials['enrollToken'],
          'code': codeAt('JBSWY3DPEHPK3PXP', DateTime.now().toUtc()),
        }),
        store,
      );
      expect(replay.statusCode, 403);
    });
  });

  group('login', () {
    test('needs setup first, then checks the code', () async {
      final store = FakeConsoleStore();
      final early = await handleLogin(post({'code': '000000'}), store);
      expect(early.statusCode, 404);

      store.adminExists = true;
      final bad = await handleLogin(post({'code': '000000'}), store);
      expect(bad.statusCode, 403);

      final good = await handleLogin(
        post({'code': codeAt('JBSWY3DPEHPK3PXP', DateTime.now().toUtc())}),
        store,
      );
      expect(good.statusCode, 200);
      expect(await good.json(), {'session': 'session-1'});
    });
  });

  group('authed console reads', () {
    Future<FakeConsoleStore> loggedIn() async {
      final store = FakeConsoleStore()
        ..adminExists = true
        ..sessions.add('s1')
        ..orgList = [const OrgRecord(id: 'ORG1', name: 'Acme')]
        ..members = [
          const MemberDose(
            memberKey: 'm1',
            dosePercent: 42,
            sessionId: 7,
            startedAt: '2026-11-30T20:00:00.000Z',
            endedAt: null,
            receivedAt: '2026-11-30T20:01:00.000Z',
            active: true,
          ),
        ];
      return store;
    }

    test('missing session is a 401', () async {
      final response = await handleConsoleOrgs(
        Request('GET', Uri.parse('http://localhost/')),
        FakeConsoleStore(),
      );
      expect(response.statusCode, 401);
    });

    test('orgs, overview, sessions, and invites shape', () async {
      final store = await loggedIn();
      final orgs = await handleConsoleOrgs(
        Request(
          'GET',
          Uri.parse('http://localhost/'),
          headers: const {'authorization': 'Bearer s1'},
        ),
        store,
      );
      expect(await orgs.json(), {
        'orgs': [
          {'id': 'ORG1', 'name': 'Acme'},
        ],
      });

      final overview = await handleConsoleOverview(
        Request(
          'GET',
          Uri.parse('http://localhost/'),
          headers: const {'authorization': 'Bearer s1'},
        ),
        store,
        FakeOrgStore(),
        'ORG1',
      );
      final body = await overview.json() as Map<String, Object?>;
      expect(body['members']! as List, hasLength(1));
      expect(body['events']! as List, isEmpty);
      expect(body['subscription'], isNull);

      final sessions = await handleConsoleSessions(
        Request(
          'GET',
          Uri.parse('http://localhost/'),
          headers: const {'authorization': 'Bearer s1'},
        ),
        store,
        'ORG1',
      );
      final sessionsBody = await sessions.json() as Map<String, Object?>;
      expect(sessionsBody['sessions'], isEmpty);

      final invites = await handleConsoleInvites(
        Request(
          'GET',
          Uri.parse('http://localhost/'),
          headers: const {'authorization': 'Bearer s1'},
        ),
        store,
        'ORG1',
      );
      final invitesBody = await invites.json() as Map<String, Object?>;
      expect(invitesBody['invites'], isEmpty);
    });
  });

  group('requestIsAdmin', () {
    test('accepts live sessions only', () async {
      final store = FakeConsoleStore()..sessions.add('s1');
      Request withAuth(String? header) => Request(
        'GET',
        Uri.parse('http://localhost/'),
        headers: header == null ? null : {'authorization': header},
      );

      expect(await requestIsAdmin(withAuth('Bearer s1'), store), isTrue);
      expect(await requestIsAdmin(withAuth('Bearer no'), store), isFalse);
      expect(await requestIsAdmin(withAuth(null), store), isFalse);
      expect(await requestIsAdmin(withAuth('s1'), store), isFalse);
    });
  });
}
