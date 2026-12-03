import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresOrgStore? _store;

/// Joins an org with an invite code.
Future<Response> onRequest(RequestContext context) async => handleRedeem(
  context.request,
  _store ??= await PostgresOrgStore.openFromEnv(),
);
