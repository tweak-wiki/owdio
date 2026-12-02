import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/sync_store.dart';
import 'package:owdio_server/src/sync_validation.dart';

/// Handles `POST /v1/sync`: validates, stores, acknowledges.
///
/// Pure over [Request]/[SyncStore] so tests drive it without a server.
Future<Response> handleSyncRequest(Request request, SyncStore store) async {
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
