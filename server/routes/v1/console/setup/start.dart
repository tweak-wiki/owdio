import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Exchanges the setup token for TOTP enrolment materials.
Future<Response> onRequest(RequestContext context) async => handleSetupStart(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
);
