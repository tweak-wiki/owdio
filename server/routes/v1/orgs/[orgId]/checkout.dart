import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';
import 'package:owdio_server/src/stripe_client.dart';

PostgresOrgStore? _store;

/// Creates a subscription Checkout session; price comes from env.
Future<Response> onRequest(RequestContext context) async => handleCheckout(
  context.request,
  _store ??= await PostgresOrgStore.openFromEnv(),
  StripeClient(
    apiKey: Platform.environment['STRIPE_SECRET_KEY'] ?? '',
  ),
  context.request.params['orgId']!,
  priceId: Platform.environment['STRIPE_PRICE_ID'],
);
