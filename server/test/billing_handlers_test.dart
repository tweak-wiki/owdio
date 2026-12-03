import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/stripe_client.dart';
import 'package:test/test.dart';

import 'fakes.dart';

Request post(Object? body) => Request.post(
  Uri.parse('http://localhost/'),
  body: body is String ? body : jsonEncode(body),
);

String sign(String payload, String secret) {
  final t = (DateTime.now().millisecondsSinceEpoch / 1000).round();
  final mac = Hmac(
    sha256,
    utf8.encode(secret),
  ).convert(utf8.encode('$t.$payload')).toString();
  return 't=$t,v1=$mac';
}

void main() {
  group('handleCheckout', () {
    StripeClient stripe() => StripeClient(
      apiKey: 'sk_test_123',
      client: MockClient(
        (_) async => http.Response('{"url":"https://checkout/x"}', 200),
      ),
    );

    test('returns the hosted url', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final response = await handleCheckout(
        post({
          'successUrl': 'https://x/success',
          'cancelUrl': 'https://x/cancel',
        }),
        store,
        stripe(),
        org.id,
        priceId: 'price_1',
      );

      expect(response.statusCode, 200);
      expect(await response.json(), {'url': 'https://checkout/x'});
    });

    test('missing price, unknown org, and Stripe failure', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final body = {
        'successUrl': 'https://x/success',
        'cancelUrl': 'https://x/cancel',
      };

      final unconfigured = await handleCheckout(
        post(body),
        store,
        stripe(),
        org.id,
        priceId: null,
      );
      expect(unconfigured.statusCode, 500);

      final unknown = await handleCheckout(
        post(body),
        store,
        stripe(),
        'nope',
        priceId: 'price_1',
      );
      expect(unknown.statusCode, 404);

      final failing = StripeClient(
        apiKey: 'k',
        client: MockClient((_) async => http.Response('x', 500)),
      );
      final failed = await handleCheckout(
        post(body),
        store,
        failing,
        org.id,
        priceId: 'price_1',
      );
      expect(failed.statusCode, 502);
    });
  });

  group('handleWebhook', () {
    Future<Response> send(
      FakeOrgStore store,
      Map<String, Object?> event, {
      String secret = 'whsec_test',
    }) async {
      final payload = jsonEncode(event);
      final request = Request.post(
        Uri.parse('http://localhost/v1/stripe/webhook'),
        headers: {'stripe-signature': sign(payload, secret)},
        body: payload,
      );
      return handleWebhook(request, store, secret: 'whsec_test');
    }

    test('bad signature is a 400', () async {
      final request = Request.post(
        Uri.parse('http://localhost/'),
        headers: const {'stripe-signature': 't=1,v1=deadbeef'},
        body: '{}',
      );
      final response = await handleWebhook(
        request,
        FakeOrgStore(),
        secret: 'whsec_test',
      );
      expect(response.statusCode, 400);
    });

    test('checkout completion links customer and activates', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final response = await send(store, {
        'type': 'checkout.session.completed',
        'data': {
          'object': {
            'client_reference_id': org.id,
            'customer': 'cus_1',
            'subscription': 'sub_1',
          },
        },
      });

      expect(response.statusCode, 200);
      final sub = (await store.subscriptionOf(org.id))!;
      expect(sub.status, 'active');
      expect(await store.findOrgByCustomer('cus_1'), org.id);
    });

    test('subscription updates and deletes flow through', () async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      await store.saveSubscription(
        orgId: org.id,
        customerId: 'cus_1',
        subscriptionId: 'sub_1',
        status: 'active',
      );

      final updated = await send(store, {
        'type': 'customer.subscription.updated',
        'data': {
          'object': {
            'id': 'sub_1',
            'customer': 'cus_1',
            'status': 'past_due',
            'current_period_end': 1798761600,
          },
        },
      });
      expect(updated.statusCode, 200);
      final sub = (await store.subscriptionOf(org.id))!;
      expect(sub.status, 'past_due');
      expect(sub.periodEnd, DateTime.utc(2027));

      final deleted = await send(store, {
        'type': 'customer.subscription.deleted',
        'data': {
          'object': {'id': 'sub_1', 'customer': 'cus_1'},
        },
      });
      expect(deleted.statusCode, 200);
      expect((await store.subscriptionOf(org.id))!.status, 'canceled');
    });

    test('unknown events are ignored, not errors', () async {
      final response = await send(FakeOrgStore(), <String, Object?>{
        'type': 'invoice.paid',
        'data': <String, Object?>{'object': <String, Object?>{}},
      });
      expect(response.statusCode, 200);

      final shapeless = await send(
        FakeOrgStore(),
        <String, Object?>{'nope': true},
      );
      expect(shapeless.statusCode, 200);
    });
  });
}
