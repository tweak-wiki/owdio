import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio/src/core/sync/org_client.dart';

void main() {
  test('redeem posts code and returns membership', () async {
    Object? url;
    final client = OrgClient(
      client: MockClient((request) async {
        url = request.url;
        return http.Response(
          '{"orgId":"ORG1","orgName":"Acme","role":"lead"}',
          200,
        );
      }),
    );

    final membership = await client.redeem(code: 'ABC123', memberKey: 'm1');

    expect(url.toString(), 'https://owdio.tweak.wiki/v1/invites/redeem');
    expect(membership.orgId, 'ORG1');
    expect(membership.orgName, 'Acme');
    expect(membership.role, 'lead');
  });

  test('redeem maps unknown and exhausted codes', () async {
    Future<String> messageFor(int status) async {
      final client = OrgClient(
        client: MockClient((_) async => http.Response('x', status)),
      );
      try {
        await client.redeem(code: 'ZZZ', memberKey: 'm1');
      } on OrgClientException catch (e) {
        return e.message;
      }
      return 'no-throw';
    }

    expect(await messageFor(404), 'Unknown invite code');
    expect(await messageFor(410), 'Invite expired or exhausted');
    expect(await messageFor(500), contains('500'));
  });

  test('status fetches role and subscription', () async {
    final client = OrgClient(
      client: MockClient((request) async {
        expect(
          request.url.toString(),
          'https://owdio.tweak.wiki/v1/orgs/ORG1/status?memberKey=m1',
        );
        return http.Response(
          '{"role":"member","subscription":{"status":"past_due"}}',
          200,
        );
      }),
    );

    final status = await client.status(orgId: 'ORG1', memberKey: 'm1');
    expect(status.role, 'member');
    expect(status.subscription, 'past_due');
    expect(status.coversSync, isFalse);
  });

  test('coversSync follows active and trialing', () {
    expect(
      const OrgStatus(role: 'member', subscription: 'active').coversSync,
      isTrue,
    );
    expect(
      const OrgStatus(role: 'member', subscription: 'trialing').coversSync,
      isTrue,
    );
    expect(
      const OrgStatus(role: null, subscription: null).coversSync,
      isFalse,
    );
  });

  test('checkout returns the hosted url', () async {
    final client = OrgClient(
      client: MockClient((request) async {
        expect(request.url.path, '/v1/orgs/ORG1/checkout');
        return http.Response('{"url":"https://checkout/x"}', 200);
      }),
    );

    final url = await client.checkout(
      orgId: 'ORG1',
      successUrl: 'https://x/s',
      cancelUrl: 'https://x/c',
    );
    expect(url, 'https://checkout/x');
  });

  test('checkout without server billing config explains itself', () async {
    final client = OrgClient(
      client: MockClient((_) async => http.Response('x', 500)),
    );
    await expectLater(
      client.checkout(orgId: 'o', successUrl: 's', cancelUrl: 'c'),
      throwsA(
        isA<OrgClientException>().having(
          (e) => e.message,
          'message',
          'Billing not configured on the server',
        ),
      ),
    );
  });

  test('transport failure is unreachable, not a throw', () async {
    final client = OrgClient(
      client: MockClient((_) async => throw http.ClientException('dns')),
    );
    await expectLater(
      client.status(orgId: 'o', memberKey: 'm'),
      throwsA(
        isA<OrgClientException>().having(
          (e) => e.message,
          'message',
          'Sync server unreachable',
        ),
      ),
    );
  });
}
