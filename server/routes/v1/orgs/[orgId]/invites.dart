import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_handlers.dart';
import 'package:owdio_server/src/console_store.dart';
import 'package:owdio_server/src/org_handlers.dart';
import 'package:owdio_server/src/org_store.dart';

PostgresOrgStore? _orgs;
PostgresConsoleStore? _console;

/// Mints invite codes for one org (console admins only).
Future<Response> onRequest(
  RequestContext context,
  String orgId,
) async {
  final console = _console ??= await PostgresConsoleStore.openFromEnv();
  return handleCreateInvite(
    context.request,
    _orgs ??= await PostgresOrgStore.openFromEnv(),
    orgId,
    isAdmin: (request) => requestIsAdmin(request, console),
  );
}
