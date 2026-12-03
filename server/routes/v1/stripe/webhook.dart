import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresOrgStore? _store;

/// Stripe event receiver; signature-verified, idempotent upserts.
Future<Response> onRequest(RequestContext context) async => handleWebhook(
  context.request,
  _store ??= await PostgresOrgStore.openFromEnv(),
  secret: Platform.environment['STRIPE_WEBHOOK_SECRET'] ?? '',
);
