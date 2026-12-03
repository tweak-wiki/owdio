import 'dart:convert';

import 'package:http/http.dart' as http;

/// Console API failure with a UI-ready [message].
class ConsoleApiException implements Exception {
  /// Creates a failure with [message].
  const ConsoleApiException(this.message);

  /// Human reason.
  final String message;

  @override
  String toString() => 'ConsoleApiException: $message';
}

/// Org list entry.
class ConsoleOrg {
  /// Creates an entry.
  const ConsoleOrg({required this.id, required this.name});

  /// Org id.
  final String id;

  /// Display name.
  final String name;
}

/// One member's latest dose.
class ConsoleMember {
  /// Creates a row.
  const ConsoleMember({
    required this.memberKey,
    required this.dosePercent,
    required this.sessionId,
    required this.active,
  });

  /// Member key (truncated for display).
  final String memberKey;

  /// Latest dose percent.
  final double dosePercent;

  /// Latest session id.
  final int sessionId;

  /// Open session uploaded recently.
  final bool active;
}

/// One exposure event.
class ConsoleEvent {
  /// Creates an event.
  const ConsoleEvent({
    required this.memberKey,
    required this.t,
    required this.kind,
    required this.detail,
  });

  /// Uploading member.
  final String memberKey;

  /// Event time (ISO).
  final String t;

  /// Event kind.
  final String kind;

  /// Human detail.
  final String detail;
}

/// One synced session.
class ConsoleSession {
  /// Creates a row.
  const ConsoleSession({
    required this.sessionId,
    required this.memberKey,
    required this.startedAt,
    required this.gigTitle,
    required this.dosePercent,
  });

  /// Client session id.
  final int sessionId;

  /// Uploading member.
  final String memberKey;

  /// Session start (ISO).
  final String startedAt;

  /// Gig tag or null.
  final String? gigTitle;

  /// Dose percent.
  final double dosePercent;
}

/// One invite code.
class ConsoleInvite {
  /// Creates a row.
  const ConsoleInvite({
    required this.code,
    required this.role,
    required this.uses,
    required this.maxUses,
  });

  /// Invite code.
  final String code;

  /// Granted role.
  final String role;

  /// Redemptions so far.
  final int uses;

  /// Max redemptions.
  final int maxUses;
}

/// Org dashboard bundle.
class ConsoleOverview {
  /// Creates a bundle.
  const ConsoleOverview({
    required this.members,
    required this.events,
    required this.subscription,
  });

  /// Per-member latest dose.
  final List<ConsoleMember> members;

  /// Last-24 h dose/peak events.
  final List<ConsoleEvent> events;

  /// Raw subscription status, null when never subscribed.
  final String? subscription;
}

/// Console API: setup, login, and authed reads.
class ConsoleApi {
  /// Talks to [baseUrl] (same origin when served) through [client].
  ConsoleApi({required this.baseUrl, http.Client? client})
    : _http = client ?? http.Client();

  /// Server origin, e.g. `https://owdio.tweak.wiki`.
  final String baseUrl;

  final http.Client _http;

  /// Whether first-run setup is still pending.
  Future<bool> needsSetup() async {
    final body = await _get('/v1/console/setup/status', null);
    return body['needsSetup']! as bool;
  }

  /// Exchanges the setup token for TOTP enrolment materials.
  Future<({String otpauthUrl, String enrollToken})> setupStart(
    String setupToken,
  ) async {
    final body = await _post('/v1/console/setup/start', {
      'setupToken': setupToken,
    }, null);
    return (
      otpauthUrl: body['otpauthUrl']! as String,
      enrollToken: body['enrollToken']! as String,
    );
  }

  /// Proves enrolment, returning an admin session.
  Future<String> setupVerify({
    required String enrollToken,
    required String code,
  }) async {
    final body = await _post('/v1/console/setup/verify', {
      'enrollToken': enrollToken,
      'code': code,
    }, null);
    return body['session']! as String;
  }

  /// Logs in with a TOTP code, returning an admin session.
  Future<String> login(String code) async {
    final body = await _post('/v1/console/login', {'code': code}, null);
    return body['session']! as String;
  }

  /// Lists orgs for [session].
  Future<List<ConsoleOrg>> orgs(String session) async {
    final body = await _get('/v1/console/orgs', session);
    return [
      for (final o in body['orgs']! as List<Object?>)
        ConsoleOrg(
          id: _row(o)['id']! as String,
          name: _row(o)['name']! as String,
        ),
    ];
  }

  /// Creates an org named [name].
  Future<ConsoleOrg> createOrg(String session, String name) async {
    final body = await _post('/v1/orgs', {'name': name}, session);
    return ConsoleOrg(
      id: body['id']! as String,
      name: body['name']! as String,
    );
  }

  /// Dashboard bundle for [orgId].
  Future<ConsoleOverview> overview(String session, String orgId) async {
    final body = await _get('/v1/console/orgs/$orgId/overview', session);
    final subscription = body['subscription'] as Map<String, Object?>?;
    return ConsoleOverview(
      members: [
        for (final m in body['members']! as List<Object?>)
          ConsoleMember(
            memberKey: _row(m)['memberKey']! as String,
            dosePercent: (_row(m)['dosePercent']! as num).toDouble(),
            sessionId: _row(m)['sessionId']! as int,
            active: _row(m)['active']! as bool,
          ),
      ],
      events: [
        for (final e in body['events']! as List<Object?>)
          ConsoleEvent(
            memberKey: _row(e)['memberKey']! as String,
            t: _row(e)['t']! as String,
            kind: _row(e)['kind']! as String,
            detail: _row(e)['detail']! as String,
          ),
      ],
      subscription: subscription?['status'] as String?,
    );
  }

  /// Session history for [orgId].
  Future<List<ConsoleSession>> sessions(String session, String orgId) async {
    final body = await _get('/v1/console/orgs/$orgId/sessions', session);
    return [
      for (final s in body['sessions']! as List<Object?>)
        ConsoleSession(
          sessionId: _row(s)['sessionId']! as int,
          memberKey: _row(s)['memberKey']! as String,
          startedAt: _row(s)['startedAt']! as String,
          gigTitle: _row(s)['gigTitle'] as String?,
          dosePercent: (_row(s)['dosePercent']! as num).toDouble(),
        ),
    ];
  }

  /// Invites for [orgId].
  Future<List<ConsoleInvite>> invites(String session, String orgId) async {
    final body = await _get('/v1/console/orgs/$orgId/invites', session);
    return [
      for (final i in body['invites']! as List<Object?>)
        ConsoleInvite(
          code: _row(i)['code']! as String,
          role: _row(i)['role']! as String,
          uses: _row(i)['uses']! as int,
          maxUses: _row(i)['maxUses']! as int,
        ),
    ];
  }

  /// Mints an invite for [orgId], returning its code.
  Future<String> createInvite(String session, String orgId) async {
    final body = await _post('/v1/orgs/$orgId/invites', {
      'role': 'member',
    }, session);
    return body['code']! as String;
  }

  Map<String, Object?> _row(Object? o) => o! as Map<String, Object?>;

  Future<Map<String, Object?>> _get(String path, String? session) async {
    final http.Response response;
    try {
      response = await _http.get(
        Uri.parse('$baseUrl$path'),
        headers: {
          if (session != null) 'authorization': 'Bearer $session',
        },
      );
    } on Exception {
      throw const ConsoleApiException('Server unreachable');
    }
    return _decoded(response);
  }

  Future<Map<String, Object?>> _post(
    String path,
    Map<String, Object?> json,
    String? session,
  ) async {
    final http.Response response;
    try {
      response = await _http.post(
        Uri.parse('$baseUrl$path'),
        headers: {
          'content-type': 'application/json',
          if (session != null) 'authorization': 'Bearer $session',
        },
        body: jsonEncode(json),
      );
    } on Exception {
      throw const ConsoleApiException('Server unreachable');
    }
    return _decoded(response);
  }

  Map<String, Object?> _decoded(http.Response response) {
    if (response.statusCode == 401) {
      throw const ConsoleApiException('Session expired — log in again');
    }
    if (response.statusCode == 403) {
      throw const ConsoleApiException('Bad token or code');
    }
    if (response.statusCode == 404) {
      throw const ConsoleApiException('Setup required');
    }
    if (response.statusCode != 200) {
      throw ConsoleApiException(
        'Request failed (HTTP ${response.statusCode})',
      );
    }
    try {
      return jsonDecode(response.body) as Map<String, Object?>;
    } on FormatException {
      throw const ConsoleApiException('Bad server response');
    }
  }
}
