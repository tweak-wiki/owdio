import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/identity_store.dart';
import 'package:owdio_server/src/json_body.dart';

/// Thrown by [TokenValidatorFn] when the provider audience is unconfigured.
class IdentityNotConfigured implements Exception {
  /// Creates the marker.
  const IdentityNotConfigured();
}

/// Validates an ID token, returning the subject or null.
typedef TokenValidatorFn =
    Future<String?> Function({
      required String provider,
      required String idToken,
    });

/// Handles `POST /v1/identities/link`.
Future<Response> handleLink(
  Request request,
  IdentityStore store, {
  required TokenValidatorFn validate,
}) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final map = body is Map<String, Object?> ? body : <String, Object?>{};
  final provider = map['provider'];
  final idToken = map['idToken'];
  final memberKey = map['memberKey'];
  if (provider is! String || idToken is! String || memberKey is! String) {
    return Response(
      statusCode: 400,
      body: 'provider, idToken, and memberKey are required',
    );
  }
  final String? subject;
  try {
    subject = await validate(provider: provider, idToken: idToken);
  } on IdentityNotConfigured {
    return Response(statusCode: 501, body: 'identity not configured');
  }
  if (subject == null) {
    return Response(statusCode: 401, body: 'bad token');
  }
  final token = await store.link(
    provider: provider,
    subject: subject,
    memberKey: memberKey,
  );
  final keys = await store.memberKeys(provider: provider, subject: subject);
  return Response.json(
    body: {'subject': subject, 'linkToken': token, 'memberKeys': keys},
  );
}

/// Handles `POST /v1/identities/unlink`.
Future<Response> handleUnlink(Request request, IdentityStore store) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final map = body is Map<String, Object?> ? body : <String, Object?>{};
  final linkToken = map['linkToken'];
  final memberKey = map['memberKey'];
  if (linkToken is! String || memberKey is! String) {
    return Response(statusCode: 400, body: 'linkToken and memberKey required');
  }
  final identity = await store.identityFor(linkToken);
  if (identity == null) {
    return Response(statusCode: 404, body: 'unknown link');
  }
  await store.unlink(provider: identity.provider, memberKey: memberKey);
  return Response.json(body: {'unlinked': true});
}

/// Handles `GET /v1/identities/history?linkToken=…`.
Future<Response> handleHistory(Request request, IdentityStore store) async {
  if (request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }
  final linkToken = request.uri.queryParameters['linkToken'];
  if (linkToken == null || linkToken.isEmpty) {
    return Response(statusCode: 400, body: 'linkToken is required');
  }
  final identity = await store.identityFor(linkToken);
  if (identity == null) {
    return Response(statusCode: 404, body: 'unknown link');
  }
  final keys = await store.memberKeys(
    provider: identity.provider,
    subject: identity.subject,
  );
  final sessions = await store.historyFor(keys);
  return Response.json(
    body: {
      'sessions': [
        for (final s in sessions)
          {
            'sessionId': s.sessionId,
            'memberKey': s.memberKey,
            'startedAt': s.startedAt,
            'endedAt': s.endedAt,
            'gigTitle': s.gigTitle,
            'dosePercent': s.dosePercent,
          },
      ],
    },
  );
}
