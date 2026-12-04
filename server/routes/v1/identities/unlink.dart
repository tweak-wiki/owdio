import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/identity_handlers.dart';
import 'package:owdio_server/src/identity_store.dart';

PostgresIdentityStore? _store;

/// Removes one device from a linked identity; local data stays put.
Future<Response> onRequest(RequestContext context) async => handleUnlink(
  context.request,
  _store ??= await PostgresIdentityStore.openFromEnv(),
);
