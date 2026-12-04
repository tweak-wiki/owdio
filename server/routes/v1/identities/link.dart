import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/identity_handlers.dart';
import 'package:owdio_server/src/identity_store.dart';
import 'package:owdio_server/src/token_validation.dart';

PostgresIdentityStore? _store;

/// Links a device member key to a validated social identity.
Future<Response> onRequest(RequestContext context) async => handleLink(
  context.request,
  _store ??= await PostgresIdentityStore.openFromEnv(),
  validate: ({required provider, required idToken}) {
    final audience = provider == googleProvider
        ? Platform.environment['GOOGLE_CLIENT_ID'] ?? ''
        : Platform.environment['APPLE_CLIENT_ID'] ?? '';
    if (audience.isEmpty) {
      throw const IdentityNotConfigured();
    }
    return validateIdentityToken(
      provider: provider,
      idToken: idToken,
      expectedAudience: audience,
    );
  },
);
