import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';

PostgresConsoleStore? _store;

/// Invite codes for one org.
Future<Response> onRequest(
  RequestContext context,
  String orgId,
) async => handleConsoleInvites(
  context.request,
  _store ??= await PostgresConsoleStore.openFromEnv(),
  orgId,
);
