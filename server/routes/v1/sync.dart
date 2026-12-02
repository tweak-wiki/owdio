import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/sync_handler.dart';
import 'package:owdio_server/src/sync_store.dart';

/// Dose-summary upload endpoint; see [handleSyncRequest].
Future<Response> onRequest(RequestContext context) async =>
    handleSyncRequest(context.request, await prodStore);
