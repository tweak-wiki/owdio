import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/identity_handlers.dart';
import 'package:owdio_server/src/identity_store.dart';

PostgresIdentityStore? _store;

/// Session summaries for every member key behind a history token.
Future<Response> onRequest(RequestContext context) async => handleHistory(
  context.request,
  _store ??= await PostgresIdentityStore.openFromEnv(),
);
