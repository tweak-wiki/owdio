import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/org_store.dart';
import 'package:owdio_server/src/sync_access.dart';
import 'package:owdio_server/src/sync_handler.dart';
import 'package:owdio_server/src/sync_store.dart';

PostgresOrgStore? _orgs;

/// Dose-summary upload endpoint; see [handleSyncRequest].
Future<Response> onRequest(RequestContext context) async {
  final orgs = _orgs ??= await PostgresOrgStore.openFromEnv();
  return handleSyncRequest(
    context.request,
    await prodStore,
    syncAccessFor(orgs),
  );
}
