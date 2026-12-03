import 'package:dart_frog/dart_frog.dart';
import 'package:owdio_server/src/console_store.dart';
import 'package:owdio_server/src/json_body.dart';
import 'package:owdio_server/src/org_store.dart';

/// Handles `GET /v1/console/setup/status`.
Future<Response> handleSetupStatus(
  Request request,
  ConsoleStore store,
) async {
  if (request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }
  return Response.json(body: {'needsSetup': await store.needsSetup()});
}

/// Handles `POST /v1/console/setup/start`.
Future<Response> handleSetupStart(
  Request request,
  ConsoleStore store,
) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final token = (body is Map<String, Object?>) ? body['setupToken'] : null;
  if (token is! String || token.isEmpty) {
    return Response(statusCode: 400, body: 'setupToken is required');
  }
  final enrolled = await store.beginEnroll(token);
  if (enrolled == null) {
    return Response(statusCode: 403, body: 'bad setup token');
  }
  return Response.json(
    body: {
      'otpauthUrl': enrolled.otpauthUrl,
      'enrollToken': enrolled.enrollToken,
    },
  );
}

/// Handles `POST /v1/console/setup/verify`.
Future<Response> handleSetupVerify(
  Request request,
  ConsoleStore store,
) async {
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
  final enrollToken = map['enrollToken'];
  final code = map['code'];
  if (enrollToken is! String || code is! String) {
    return Response(statusCode: 400, body: 'enrollToken and code required');
  }
  final session = await store.verifyEnroll(
    enrollToken: enrollToken,
    code: code,
    now: DateTime.now(),
  );
  if (session == null) {
    return Response(statusCode: 403, body: 'bad code');
  }
  return Response.json(body: {'session': session});
}

/// Handles `POST /v1/console/login`.
Future<Response> handleLogin(Request request, ConsoleStore store) async {
  if (request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }
  if (await store.needsSetup()) {
    return Response(statusCode: 404, body: 'setup required');
  }
  final Object? body;
  try {
    body = await readJsonBody(request);
  } on BadRequest catch (e) {
    return Response(statusCode: 400, body: e.message);
  }
  final code = (body is Map<String, Object?>) ? body['code'] : null;
  if (code is! String) {
    return Response(statusCode: 400, body: 'code is required');
  }
  final session = await store.login(code: code, now: DateTime.now());
  if (session == null) {
    return Response(statusCode: 403, body: 'bad code');
  }
  return Response.json(body: {'session': session});
}

/// Whether [request] carries a live admin session.
Future<bool> requestIsAdmin(Request request, ConsoleStore store) async {
  final header = request.headers['authorization'] ?? '';
  final token = header.startsWith('Bearer ') ? header.substring(7) : '';
  return token.isNotEmpty && await store.checkSession(token);
}

/// Runs [run] for authed admins, else 401.
Future<Response> _guard(
  Request request,
  ConsoleStore store,
  Future<Response> Function() run,
) async {
  if (!await requestIsAdmin(request, store)) {
    return Response(statusCode: 401, body: 'auth required');
  }
  return run();
}

/// Handles `GET /v1/console/orgs`.
Future<Response> handleConsoleOrgs(
  Request request,
  ConsoleStore store,
) => _guard(request, store, () async {
  final orgs = await store.orgs();
  return Response.json(
    body: {
      'orgs': [
        for (final org in orgs) {'id': org.id, 'name': org.name},
      ],
    },
  );
});

/// Handles `GET /v1/console/orgs/:orgId/overview`.
Future<Response> handleConsoleOverview(
  Request request,
  ConsoleStore store,
  OrgStore orgs,
  String orgId,
) => _guard(request, store, () async {
  if (request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }
  final members = await store.memberOverview(orgId);
  final events = await store.recentEvents(orgId);
  final subscription = await orgs.subscriptionOf(orgId);
  return Response.json(
    body: {
      'members': [
        for (final m in members)
          {
            'memberKey': m.memberKey,
            'dosePercent': m.dosePercent,
            'sessionId': m.sessionId,
            'startedAt': m.startedAt,
            'endedAt': m.endedAt,
            'receivedAt': m.receivedAt,
            'active': m.active,
          },
      ],
      'events': [
        for (final e in events)
          {
            'memberKey': e.memberKey,
            't': e.t,
            'kind': e.kind,
            'detail': e.detail,
          },
      ],
      'subscription': subscription == null
          ? null
          : {
              'status': subscription.status,
              'periodEnd': subscription.periodEnd?.toIso8601String(),
            },
    },
  );
});

/// Handles `GET /v1/console/orgs/:orgId/sessions`.
Future<Response> handleConsoleSessions(
  Request request,
  ConsoleStore store,
  String orgId,
) => _guard(request, store, () async {
  if (request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }
  final limit = int.tryParse(request.uri.queryParameters['limit'] ?? '') ?? 100;
  final sessions = await store.sessionHistory(orgId, limit: limit);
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
            'receivedAt': s.receivedAt,
          },
      ],
    },
  );
});

/// Handles `GET /v1/console/orgs/:orgId/invites`.
Future<Response> handleConsoleInvites(
  Request request,
  ConsoleStore store,
  String orgId,
) => _guard(request, store, () async {
  if (request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }
  final invites = await store.invitesOf(orgId);
  return Response.json(
    body: {
      'invites': [
        for (final i in invites)
          {
            'code': i.code,
            'role': i.role,
            'maxUses': i.maxUses,
            'uses': i.uses,
            'expiresAt': i.expiresAt.toIso8601String(),
          },
      ],
    },
  );
});
