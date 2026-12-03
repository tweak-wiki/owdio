import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio_server/src/stripe_client.dart';
import 'package:test/test.dart';

String sign(String payload, String secret, int timestamp) {
  final mac = Hmac(
    sha256,
    utf8.encode(secret),
  ).convert(utf8.encode('$timestamp.$payload')).toString();
  return 't=$timestamp,v1=$mac';
}

void main() {
  group('StripeClient.createCheckoutSession', () {
    test('posts form-encoded and returns the url', () async {
      Uri? url;
      Map<String, String>? headers;
      String? body;
      final stripe = StripeClient(
        apiKey: 'sk_test_123',
        client: MockClient((request) async {
          url = request.url;
          headers = request.headers;
          body = request.body;
          return http.Response('{"id":"cs_1","url":"https://checkout/x"}', 200);
        }),
      );

      final sessionUrl = await stripe.createCheckoutSession(
        priceId: 'price_1',
        orgId: 'ORG1',
        successUrl: 'https://x/success',
        cancelUrl: 'https://x/cancel',
      );

      expect(sessionUrl, 'https://checkout/x');
      expect(url.toString(), 'https://api.stripe.com/v1/checkout/sessions');
      expect(
        headers!['authorization'],
        'Basic ${base64Encode(utf8.encode('sk_test_123:'))}',
      );
      expect(body, contains('mode=subscription'));
      expect(body, contains('line_items%5B0%5D%5Bprice%5D=price_1'));
      expect(body, contains('client_reference_id=ORG1'));
    });

    test('non-200 and missing url throw', () async {
      final failing = StripeClient(
        apiKey: 'k',
        client: MockClient((_) async => http.Response('nope', 500)),
      );
      await expectLater(
        failing.createCheckoutSession(
          priceId: 'p',
          orgId: 'o',
          successUrl: 'https://x/s',
          cancelUrl: 'https://x/c',
        ),
        throwsA(isA<StripeException>()),
      );

      final nourl = StripeClient(
        apiKey: 'k',
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      await expectLater(
        nourl.createCheckoutSession(
          priceId: 'p',
          orgId: 'o',
          successUrl: 'https://x/s',
          cancelUrl: 'https://x/c',
        ),
        throwsA(isA<StripeException>()),
      );
    });
  });

  group('StripeClient.verifyWebhookSignature', () {
    const secret = 'whsec_test';
    const payload = '{"id":"evt_1"}';
    final now = DateTime.utc(2026, 12, 2);

    String headerAt(DateTime at) => sign(
      payload,
      secret,
      (at.millisecondsSinceEpoch / 1000).round(),
    );

    test('accepts a fresh valid signature', () {
      expect(
        StripeClient.verifyWebhookSignature(
          payload: payload,
          header: headerAt(now),
          secret: secret,
          now: now,
        ),
        isTrue,
      );
    });

    test('rejects tampering, staleness, and garbage', () {
      expect(
        StripeClient.verifyWebhookSignature(
          payload: '{"id":"evt_2"}',
          header: headerAt(now),
          secret: secret,
          now: now,
        ),
        isFalse,
      );
      expect(
        StripeClient.verifyWebhookSignature(
          payload: payload,
          header: headerAt(now.subtract(const Duration(minutes: 10))),
          secret: secret,
          now: now,
        ),
        isFalse,
      );
      expect(
        StripeClient.verifyWebhookSignature(
          payload: payload,
          header: 'garbage',
          secret: secret,
          now: now,
        ),
        isFalse,
      );
      expect(
        StripeClient.verifyWebhookSignature(
          payload: payload,
          header: headerAt(now),
          secret: 'wrong',
          now: now,
        ),
        isFalse,
      );
    });
  });
}
