import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Reports whether first-run setup is still pending.
Future<Response> onRequest(RequestContext context) async => handleSetupStatus(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
);
