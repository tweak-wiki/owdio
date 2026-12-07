import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:test/test.dart';

import 'fakes.dart';

Request post(Object? body, [String path = '/']) => Request.post(
  Uri.parse('http://localhost$path'),
  body: body is String ? body : jsonEncode(body),
);

void main() {
  group('handleCreateOrg', () {
    test('creates and returns the org', () async {
      final response = await handleCreateOrg(
        post({'name': 'Acme'}),
        FakeOrgStore(),
        isAdmin: (_) async => true,
      );

      expect(response.statusCode, 200);
      final body = await response.json() as Map<String, Object?>;
      expect(body['name'], 'Acme');
      expect(body['id']! as String, isNotEmpty);
    });

    test('rejects blank names and non-POST', () async {
      final blank = await handleCreateOrg(
        post({'name': '  '}),
        FakeOrgStore(),
        isAdmin: (_) async => true,
      );
      expect(blank.statusCode, 400);

      final get = await handleCreateOrg(
        Request('GET', Uri.parse('http://localhost/')),
        FakeOrgStore(),
        isAdmin: (_) async => true,
      );
      expect(get.statusCode, 405);

      final denied = await handleCreateOrg(
        post({'name': 'Acme'}),
        FakeOrgStore(),
        isAdmin: (_) async => false,
      );
      expect(denied.statusCode, 401);
      expect(get.statusCode, 405);
    });
  });

  group('handleCreateInvite', () {
    test('mints a code for the org', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final response = await handleCreateInvite(
        post({'role': 'lead'}),
        store,
        org.id,
        isAdmin: (_) async => true,
      );

      expect(response.statusCode, 200);
      final body = await response.json() as Map<String, Object?>;
      expect(body['code']! as String, isNotEmpty);
    });

    test('rejects unknown orgs and bad roles', () async {
      final store = FakeOrgStore();
      final missing = await handleCreateInvite(
        post({}),
        store,
        'nope',
        isAdmin: (_) async => true,
      );
      expect(missing.statusCode, 404);

      final org = await store.createOrg('Acme');
      final badRole = await handleCreateInvite(
        post({'role': 'owner'}),
        store,
        org.id,
        isAdmin: (_) async => true,
      );
      expect(badRole.statusCode, 400);

      final denied = await handleCreateInvite(
        post({}),
        store,
        org.id,
        isAdmin: (_) async => false,
      );
      expect(denied.statusCode, 401);
    });
  });

  group('handleRedeem', () {
    test('joins the member and reports org and role', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final invite = await store.createInvite(orgId: org.id, role: 'lead');
      final response = await handleRedeem(
        post({'code': invite.code, 'memberKey': 'm1'}),
        store,
      );

      expect(response.statusCode, 200);
      expect(await response.json(), {
        'orgId': org.id,
        'orgName': 'Acme',
        'role': 'lead',
      });
      expect(
        await store.memberRole(orgId: org.id, memberKey: 'm1'),
        'lead',
      );
    });

    test('maps invite failures to status', () async {
      final store = FakeOrgStore();
      final unknown = await handleRedeem(
        post({'code': 'NOPE12', 'memberKey': 'm1'}),
        store,
      );
      expect(unknown.statusCode, 404);

      final missing = await handleRedeem(post({}), store);
      expect(missing.statusCode, 400);
    });

    test('rejoin consumes no use; the next member can still join', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final invite = await store.createInvite(orgId: org.id, maxUses: 2);

      final first = await handleRedeem(
        post({'code': invite.code, 'memberKey': 'm1'}),
        store,
      );
      expect(first.statusCode, 200);
      final rejoin = await handleRedeem(
        post({'code': invite.code, 'memberKey': 'm1'}),
        store,
      );
      expect(rejoin.statusCode, 200);
      expect((await store.findInvite(invite.code))!.uses, 1);

      final second = await handleRedeem(
        post({'code': invite.code, 'memberKey': 'm2'}),
        store,
      );
      expect(second.statusCode, 200);
      final exhausted = await handleRedeem(
        post({'code': invite.code, 'memberKey': 'm3'}),
        store,
      );
      expect(exhausted.statusCode, 410);
    });
  });

  group('handleStatus', () {
    test('reports role and subscription', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final invite = await store.createInvite(orgId: org.id);
      await store.redeem(code: invite.code, memberKey: 'm1');
      await store.saveSubscription(
        orgId: org.id,
        status: 'active',
        periodEnd: DateTime.utc(2027),
      );
      final response = await handleStatus(
        Request(
          'GET',
          Uri.parse('http://localhost/?memberKey=m1'),
        ),
        store,
        org.id,
      );

      expect(response.statusCode, 200);
      expect(await response.json(), {
        'role': 'member',
        'subscription': {
          'status': 'active',
          'periodEnd': '2027-01-01T00:00:00.000Z',
        },
      });
    });

    test('strangers and unsubscribed orgs read null', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final response = await handleStatus(
        Request(
          'GET',
          Uri.parse('http://localhost/?memberKey=ghost'),
        ),
        store,
        org.id,
      );

      expect(await response.json(), {'role': null, 'subscription': null});
    });
  });
}
