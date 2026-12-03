import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Proves TOTP enrolment, creating the admin and a session.
Future<Response> onRequest(RequestContext context) async => handleSetupVerify(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
);
