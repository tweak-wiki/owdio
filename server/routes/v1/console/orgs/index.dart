import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Lists orgs for the authed console.
Future<Response> onRequest(RequestContext context) async => handleConsoleOrgs(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
);
