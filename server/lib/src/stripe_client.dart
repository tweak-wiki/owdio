import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// Minimal Stripe surface: subscription Checkout + webhook verification.
///
/// Raw API calls (no SDK): two endpoints, form-encoded per Stripe's API.
/// TEST mode in #21 (live keys are #51's operator-gated run).
class StripeClient {
  /// Calls api.stripe.com with [apiKey].
  StripeClient({required this.apiKey, http.Client? client})
    : _http = client ?? http.Client();

  /// Secret key (`sk_test_…` in #21).
  final String apiKey;

  final http.Client _http;

  /// Creates a subscription Checkout session for [orgId], returning the
  /// hosted URL the client opens. [priceId] comes from env.
  Future<String> createCheckoutSession({
    required String priceId,
    required String orgId,
    required String successUrl,
    required String cancelUrl,
  }) async {
    final body =
        {
              'mode': 'subscription',
              'line_items[0][price]': priceId,
              'line_items[0][quantity]': '1',
              'client_reference_id': orgId,
              'success_url': successUrl,
              'cancel_url': cancelUrl,
            }.entries
            .map(
              (e) =>
                  '${Uri.encodeQueryComponent(e.key)}='
                  '${Uri.encodeQueryComponent(e.value)}',
            )
            .join('&');
    final response = await _http.post(
      Uri.parse('https://api.stripe.com/v1/checkout/sessions'),
      headers: {
        'authorization': 'Basic ${base64Encode(utf8.encode('$apiKey:'))}',
        'content-type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );
    if (response.statusCode != 200) {
      throw StripeException(
        'checkout failed (HTTP ${response.statusCode})',
      );
    }
    final url = (jsonDecode(response.body) as Map<String, Object?>)['url'];
    if (url is! String) {
      throw const StripeException('checkout session has no url');
    }
    return url;
  }

  /// Verifies a `Stripe-Signature` [header] over the raw [payload].
  static bool verifyWebhookSignature({
    required String payload,
    required String header,
    required String secret,
    int toleranceSeconds = 300,
    DateTime? now,
  }) {
    var timestamp = '';
    final signatures = <String>[];
    for (final part in header.split(',')) {
      final kv = part.split('=');
      if (kv.length != 2) {
        continue;
      }
      if (kv[0] == 't') {
        timestamp = kv[1];
      } else if (kv[0].startsWith('v')) {
        signatures.add(kv[1]);
      }
    }
    final sentAt = int.tryParse(timestamp);
    final current = ((now ?? DateTime.now()).millisecondsSinceEpoch / 1000)
        .round();
    if (sentAt == null || (current - sentAt).abs() > toleranceSeconds) {
      return false;
    }
    final expected = Hmac(
      sha256,
      utf8.encode(secret),
    ).convert(utf8.encode('$timestamp.$payload')).toString();
    return signatures.any((s) => _constantTimeEqual(s, expected));
  }

  static bool _constantTimeEqual(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

/// Stripe API failure.
class StripeException implements Exception {
  /// Creates a failure with [message].
  const StripeException(this.message);

  /// Human reason.
  final String message;

  @override
  String toString() => 'StripeException: $message';
}
