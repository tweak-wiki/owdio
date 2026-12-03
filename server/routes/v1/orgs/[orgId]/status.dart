import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresOrgStore? _store;

/// Membership role + subscription state for one org.
Future<Response> onRequest(RequestContext context) async => handleStatus(
  context.request,
  _store ??= await PostgresOrgStore.openFromEnv(),
  context.request.params['orgId']!,
);
