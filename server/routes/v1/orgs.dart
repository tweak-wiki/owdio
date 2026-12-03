import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresOrgStore? _store;

/// Creates orgs; the console manages them from here in #22.
Future<Response> onRequest(RequestContext context) async => handleCreateOrg(
  context.request,
  _store ??= await PostgresOrgStore.openFromEnv(),
);
