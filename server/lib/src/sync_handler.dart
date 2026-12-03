import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/sync_access.dart';
import 'package:owdio_server/src/sync_store.dart';
import 'package:owdio_server/src/sync_validation.dart';

/// Handles `POST /v1/sync`: validates, gates on membership + subscription,
/// stores, acknowledges.
///
/// Pure over [Request]/[SyncStore]/[SyncAccess] so tests drive it without
/// a server.
Future<Response> handleSyncRequest(
  Request request,
  SyncStore store,
  SyncAccess access,
) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  final Object? body;
  try {
    body = await request.json();
  } on FormatException catch (_) {
    return Response(statusCode: 400, body: 'invalid JSON');
  }
  final rejection = validateSyncPayload(body);
  if (rejection != null) {
    return Response(statusCode: 400, body: rejection);
  }
  final payload = body! as Map<String, Object?>;
  final verdict = await access(
    orgId: payload['orgId']! as String,
    memberKey: payload['memberKey']! as String,
  );
  if (!verdict.allowed) {
    return Response(statusCode: verdict.status, body: verdict.reason);
  }
  try {
    await store(
      SyncBatch(
        orgId: payload['orgId']! as String,
        sessionId: (payload['session']! as Map<String, Object?>)['id']! as int,
        payload: payload,
      ),
    );
  } on Exception catch (_) {
    return Response(statusCode: 503, body: 'store unavailable');
  }
  return Response.json(body: {'ok': true});
}
