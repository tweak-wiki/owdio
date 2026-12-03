import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Admin login with a TOTP code.
Future<Response> onRequest(RequestContext context) async => handleLogin(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
);
