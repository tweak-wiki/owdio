import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresOrgStore? _store;

/// Mints invite codes for one org.
Future<Response> onRequest(RequestContext context) async => handleCreateInvite(
  context.request,
  _store ??= await PostgresOrgStore.openFromEnv(),
  context.request.params['orgId']!,
);
