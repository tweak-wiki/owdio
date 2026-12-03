import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresConsoleStore? _console;
PostgresOrgStore? _orgs;

/// Per-member dose, 24 h events, and subscription for one org.
Future<Response> onRequest(
  RequestContext context,
  String orgId,
) async => handleConsoleOverview(
  context.request,
  _console ??= await PostgresConsoleStore.openFromEnv(),
  _orgs ??= await PostgresOrgStore.openFromEnv(),
  orgId,
);
