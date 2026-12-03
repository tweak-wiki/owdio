import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Session history for one org, newest first.
Future<Response> onRequest(
  RequestContext context,
  String orgId,
) async => handleConsoleSessions(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
  orgId,
);
