import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio/src/core/identity/identity_client.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Scriptable [SignInProvider].
class FakeSignIn implements SignInProvider {
  /// Token to return, or null for cancel.
  String? token = 'id-token';

  /// Failure to throw instead.
  Exception? failure;

  @override
  Future<String?> signIn() async {
    if (failure != null) {
      throw failure!;
    }
    return token;
  }
}

LinkedSession row(String member, String started) => LinkedSession(
  memberKey: member,
  sessionId: 1,
  startedAt: started,
  endedAt: null,
  gigTitle: null,
  dosePercent: 10,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late OrgStore orgs;
  late FakeSignIn google;
  late FakeSignIn apple;

  IdentityService serviceFor(Map<String, Object?> routes) => IdentityService(
    prefs: prefs,
    orgs: orgs,
    client: IdentityClient(
      baseUrl: 'http://x',
      client: MockClient((request) async {
        final hit = routes['${request.method} ${request.url.path}'];
        if (hit is int) {
          return http.Response('', hit);
        }
        return http.Response(jsonEncode(hit), 200);
      }),
    ),
    providers: {googleProviderId: google, appleProviderId: apple},
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sync.member.v1': 'm1'});
    prefs = await SharedPreferences.getInstance();
    orgs = OrgStore(prefs);
    google = FakeSignIn();
    apple = FakeSignIn();
  });

  Map<String, Object?> linkRoutes(String token) => {
    'POST /v1/identities/link': {
      'subject': 'sub-1',
      'linkToken': token,
      'memberKeys': ['m1'],
    },
  };

  test('link stores the token; unlink clears it', () async {
    final service = serviceFor(linkRoutes('tok-1'));
    expect(service.links(), isEmpty);
    await service.link(googleProviderId);
    expect(service.links()['google']!.linkToken, 'tok-1');

    // A new service over the same prefs sees the stored link.
    final again = serviceFor({
      'POST /v1/identities/unlink': {'unlinked': true},
    });
    expect(again.links(), hasLength(1));
    await again.unlink(googleProviderId);
    expect(again.links(), isEmpty);
  });

  test('providers link and unlink independently', () async {
    final service = serviceFor(linkRoutes('tok-1'));
    await service.link(googleProviderId);
    await service.link(appleProviderId);
    expect(service.links().keys, containsAll(['google', 'apple']));

    final again = serviceFor({
      'POST /v1/identities/unlink': {'unlinked': true},
    });
    await again.unlink(googleProviderId);
    expect(again.links().keys, ['apple']);
  });

  test('cancel and failure surface messages, store nothing', () async {
    final service = serviceFor(linkRoutes('tok-1'));
    google.token = null;
    await expectLater(
      service.link(googleProviderId),
      throwsA(
        isA<IdentityException>().having(
          (e) => e.message,
          'message',
          'Sign-in was cancelled',
        ),
      ),
    );
    google.token = 'id-token';
    google.failure = Exception('native boom');
    await expectLater(
      service.link(googleProviderId),
      throwsA(
        isA<IdentityException>().having(
          (e) => e.message,
          'message',
          'Sign-in failed — try again',
        ),
      ),
    );
    expect(service.links(), isEmpty);
  });

  test('pullHistory merges providers newest first', () async {
    await prefs.setString(
      'identity.links.v1',
      jsonEncode({
        'google': {'subject': 'sub-1', 'linkToken': 'tok-1'},
        'apple': {'subject': 'sub-2', 'linkToken': 'tok-2'},
      }),
    );
    final service = IdentityService(
      prefs: prefs,
      orgs: orgs,
      client: IdentityClient(
        baseUrl: 'http://x',
        client: MockClient((request) async {
          final token = request.url.queryParameters['linkToken'];
          final started = token == 'tok-1'
              ? '2026-12-03T10:00:00Z'
              : '2026-12-03T12:00:00Z';
          return http.Response(
            jsonEncode({
              'sessions': [
                {
                  'sessionId': 1,
                  'memberKey': 'm2',
                  'startedAt': started,
                  'endedAt': null,
                  'gigTitle': null,
                  'dosePercent': 10.0,
                },
              ],
            }),
            200,
          );
        }),
      ),
      providers: {googleProviderId: google, appleProviderId: apple},
    );
    final history = await service.pullHistory();
    expect(history.map((s) => s.startedAt), [
      '2026-12-03T12:00:00Z',
      '2026-12-03T10:00:00Z',
    ]);
  });

  group('mergeHistories', () {
    test('sorts newest first', () {
      final merged = mergeHistories(
        local: [row('m1', '2026-12-03T10:00:00Z')],
        linked: [row('m2', '2026-12-03T12:00:00Z')],
      );
      expect(merged.map((s) => s.memberKey), ['m2', 'm1']);
    });

    test('drops linked rows already on this device', () {
      final merged = mergeHistories(
        local: [row('m1', '2026-12-03T10:00:00Z')],
        linked: [
          row('m1', '2026-12-03T10:00:00Z'),
          row('m2', '2026-12-03T10:00:00Z'),
        ],
      );
      // Same member + start: same session; other member: kept.
      expect(merged.map((s) => s.memberKey), ['m1', 'm2']);
    });
  });
}
