import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:otp/otp.dart';
import 'package:owdio_server/src/org_store.dart';
import 'package:owdio_server/src/totp.dart';
import 'package:postgres/postgres.dart';

/// Admin session lifetime.
const Duration adminSessionLifetime = Duration(hours: 24);

/// One member's latest synced dose.
class MemberDose {
  /// Creates a row for [memberKey].
  const MemberDose({
    required this.memberKey,
    required this.dosePercent,
    required this.sessionId,
    required this.startedAt,
    required this.endedAt,
    required this.receivedAt,
    required this.active,
  });

  /// Member key.
  final String memberKey;

  /// Latest dose percent.
  final double dosePercent;

  /// Latest session id.
  final int sessionId;

  /// Session start (ISO).
  final String startedAt;

  /// Session end (ISO) or null.
  final String? endedAt;

  /// Batch receipt (ISO).
  final String receivedAt;

  /// Open session uploaded within the last 10 minutes.
  final bool active;
}

/// One synced session, newest first.
class SessionSummary {
  /// Creates a row.
  const SessionSummary({
    required this.sessionId,
    required this.memberKey,
    required this.startedAt,
    required this.endedAt,
    required this.gigTitle,
    required this.dosePercent,
    required this.receivedAt,
  });

  /// Client session id.
  final int sessionId;

  /// Uploading member.
  final String memberKey;

  /// Session start (ISO).
  final String startedAt;

  /// Session end (ISO) or null.
  final String? endedAt;

  /// Gig tag or null.
  final String? gigTitle;

  /// Dose percent.
  final double dosePercent;

  /// Batch receipt (ISO).
  final String receivedAt;
}

/// One exposure event from a synced batch.
class ConsoleEvent {
  /// Creates an event for [memberKey].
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

/// Console admin + dashboard persistence.
abstract class ConsoleStore {
  /// True while no admin exists (setup flow).
  Future<bool> needsSetup();

  /// Returns the setup token, creating and printing it once.
  /// Returns the empty string once setup is complete (safe to call on boot).
  Future<String> ensureSetupToken();

  /// Begins enrolment: validates [setupToken], returns the otpauth URL
  /// and a single-use enroll token, or null.
  Future<({String otpauthUrl, String enrollToken})?> beginEnroll(
    String setupToken,
  );

  /// Verifies TOTP enrolment; returns a session token or null.
  Future<String?> verifyEnroll({
    required String enrollToken,
    required String code,
    required DateTime now,
  });

  /// Verifies an admin login code; returns a session token or null.
  Future<String?> login({required String code, required DateTime now});

  /// Whether [token] is a live admin session.
  Future<bool> checkSession(String token);

  /// All orgs, oldest first.
  Future<List<OrgRecord>> orgs();

  /// Latest dose per member of [orgId].
  Future<List<MemberDose>> memberOverview(String orgId);

  /// Recent sessions of [orgId], newest first.
  Future<List<SessionSummary>> sessionHistory(String orgId, {int limit = 100});

  /// Invites of [orgId].
  Future<List<InviteRecord>> invitesOf(String orgId);

  /// Dose/peak events from the last 24 h of [orgId] batches, newest first.
  Future<List<ConsoleEvent>> recentEvents(String orgId);
}

/// Postgres-backed [ConsoleStore].
class PostgresConsoleStore implements ConsoleStore {
  /// Wraps [connection].
  PostgresConsoleStore(this.connection);

  /// Opens from `DATABASE_URL` (or a local-dev default).
  static Future<PostgresConsoleStore> openFromEnv() async {
    final url =
        Platform.environment['DATABASE_URL'] ??
        'postgres://owdio:owdio@localhost:5432/owdio?sslmode=disable';
    return PostgresConsoleStore(await Connection.openFromUrl(url));
  }

  /// Database connection.
  final Connection connection;

  @override
  Future<bool> needsSetup() async {
    final rows = await connection.execute(Sql('SELECT COUNT(*) FROM admins'));
    return (rows.single[0]! as int) == 0;
  }

  @override
  Future<String> ensureSetupToken() async {
    final rows = await connection.execute(
      Sql('SELECT setup_token, used FROM console_setup WHERE id = 1'),
    );
    if (rows.isNotEmpty) {
      final row = rows.single;
      if (row[1]! as bool) {
        return '';
      }
      return row[0]! as String;
    }
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final token = String.fromCharCodes([
      for (var i = 0; i < 24; i++)
        alphabet.codeUnitAt(random.nextInt(alphabet.length)),
    ]);
    await connection.execute(
      Sql(r'INSERT INTO console_setup (id, setup_token) VALUES (1, $1)'),
      parameters: [token],
    );
    // ignore: avoid_print, the operator reads this from the server logs.
    print('OWDIO SETUP TOKEN (single use): $token');
    return token;
  }

  @override
  Future<({String otpauthUrl, String enrollToken})?> beginEnroll(
    String setupToken,
  ) async {
    final rows = await connection.execute(
      Sql(r'SELECT used FROM console_setup WHERE id = 1 AND setup_token = $1'),
      parameters: [setupToken],
    );
    if (rows.isEmpty || rows.single[0]! as bool) {
      return null;
    }
    final secret = OTP.randomSecret();
    final enroll = _token(32);
    await connection.execute(
      Sql(
        r'UPDATE console_setup SET enroll_token = $1, totp_secret = $2 '
        'WHERE id = 1',
      ),
      parameters: [enroll, secret],
    );
    return (
      otpauthUrl: otpauthUrl(account: 'owdio:admin', secret: secret),
      enrollToken: enroll,
    );
  }

  @override
  Future<String?> verifyEnroll({
    required String enrollToken,
    required String code,
    required DateTime now,
  }) async {
    final rows = await connection.execute(
      Sql(
        'SELECT totp_secret, used FROM console_setup '
        r'WHERE id = 1 AND enroll_token = $1',
      ),
      parameters: [enrollToken],
    );
    final row = rows.isEmpty ? null : rows.single;
    if (row == null || row[0] == null || row[1]! as bool) {
      return null;
    }
    if (!verifyTotp(
      secret: row[0]! as String,
      code: code,
      now: now,
    )) {
      return null;
    }
    await connection.execute(
      Sql(
        r'INSERT INTO admins (name, totp_secret) VALUES ($1, $2) '
        r'ON CONFLICT (name) DO UPDATE SET totp_secret = $2',
      ),
      parameters: ['admin', row[0]! as String],
    );
    await connection.execute(
      Sql('UPDATE console_setup SET used = TRUE WHERE id = 1'),
    );
    return _mintSession('admin');
  }

  @override
  Future<String?> login({required String code, required DateTime now}) async {
    final rows = await connection.execute(
      Sql(r'SELECT totp_secret FROM admins WHERE name = $1'),
      parameters: ['admin'],
    );
    if (rows.isEmpty) {
      return null;
    }
    if (!verifyTotp(
      secret: rows.single[0]! as String,
      code: code,
      now: now,
    )) {
      return null;
    }
    return _mintSession('admin');
  }

  @override
  Future<bool> checkSession(String token) async {
    final rows = await connection.execute(
      Sql(r'SELECT expires_at FROM admin_sessions WHERE token = $1'),
      parameters: [token],
    );
    if (rows.isEmpty) {
      return false;
    }
    final expires = (rows.single[0]! as DateTime).toUtc();
    if (expires.isBefore(DateTime.now().toUtc())) {
      await connection.execute(
        Sql(r'DELETE FROM admin_sessions WHERE token = $1'),
        parameters: [token],
      );
      return false;
    }
    return true;
  }

  @override
  Future<List<OrgRecord>> orgs() async {
    final rows = await connection.execute(
      Sql('SELECT id, name FROM orgs ORDER BY id'),
    );
    return [
      for (final row in rows)
        OrgRecord(id: row[0]! as String, name: row[1]! as String),
    ];
  }

  @override
  Future<List<MemberDose>> memberOverview(String orgId) async {
    final rows = await connection.execute(
      Sql(
        "SELECT DISTINCT ON (payload->>'memberKey') payload, received_at "
        r'FROM sync_batches WHERE org_id = $1 '
        "ORDER BY payload->>'memberKey', received_at DESC",
      ),
      parameters: [orgId],
    );
    final out = <MemberDose>[];
    for (final row in rows) {
      final payload = jsonDecode(row[0]! as String) as Map<String, Object?>;
      final session = payload['session']! as Map<String, Object?>;
      final dose = payload['dose']! as Map<String, Object?>;
      final received = (row[1]! as DateTime).toUtc();
      final ended = session['endedAt'] as String?;
      out.add(
        MemberDose(
          memberKey: payload['memberKey']! as String,
          dosePercent: (dose['percent']! as num).toDouble(),
          sessionId: session['id']! as int,
          startedAt: session['startedAt']! as String,
          endedAt: ended,
          receivedAt: received.toIso8601String(),
          active:
              ended == null &&
              received.isAfter(
                DateTime.now().toUtc().subtract(const Duration(minutes: 10)),
              ),
        ),
      );
    }
    return out;
  }

  @override
  Future<List<SessionSummary>> sessionHistory(
    String orgId, {
    int limit = 100,
  }) async {
    final rows = await connection.execute(
      Sql(
        'SELECT payload, received_at FROM sync_batches '
        r'WHERE org_id = $1 ORDER BY received_at DESC LIMIT $2',
      ),
      parameters: [orgId, limit.clamp(1, 500)],
    );
    return [
      for (final row in rows)
        summaryFromBatch(
          jsonDecode(row[0]! as String) as Map<String, Object?>,
          (row[1]! as DateTime).toUtc(),
        ),
    ];
  }

  @override
  Future<List<InviteRecord>> invitesOf(String orgId) async {
    final rows = await connection.execute(
      Sql(
        'SELECT code, role, max_uses, uses, expires_at FROM invites '
        r'WHERE org_id = $1 ORDER BY code',
      ),
      parameters: [orgId],
    );
    return [
      for (final row in rows)
        InviteRecord(
          code: row[0]! as String,
          orgId: orgId,
          role: row[1]! as String,
          maxUses: row[2]! as int,
          uses: row[3]! as int,
          expiresAt: (row[4]! as DateTime).toUtc(),
        ),
    ];
  }

  @override
  Future<List<ConsoleEvent>> recentEvents(String orgId) async {
    final rows = await connection.execute(
      Sql(
        r'''
SELECT payload FROM sync_batches
WHERE org_id = $1 AND received_at > now() - interval '24 hours'
ORDER BY received_at DESC LIMIT 500''',
      ),
      parameters: [orgId],
    );
    final out = <ConsoleEvent>[];
    for (final row in rows) {
      final payload = jsonDecode(row[0]! as String) as Map<String, Object?>;
      final memberKey = payload['memberKey']! as String;
      for (final event in payload['events']! as List<Object?>) {
        final item = event! as Map<String, Object?>;
        if (item['kind'] == 'dose' || item['kind'] == 'peak') {
          out.add(
            ConsoleEvent(
              memberKey: memberKey,
              t: item['t']! as String,
              kind: item['kind']! as String,
              detail: item['detail']! as String,
            ),
          );
        }
      }
    }
    return out;
  }

  Future<String> _mintSession(String admin) async {
    final token = _token(48);
    await connection.execute(
      Sql(
        'INSERT INTO admin_sessions (token, admin_name, expires_at) '
        r'VALUES ($1, $2, $3)',
      ),
      parameters: [
        token,
        admin,
        DateTime.now().toUtc().add(adminSessionLifetime),
      ],
    );
    return token;
  }

  static String _token(int hexChars) {
    final random = Random.secure();
    return [
      for (var i = 0; i < hexChars; i++) '0123456789abcdef'[random.nextInt(16)],
    ].join();
  }
}

/// Parses a sync batch into a session summary.
SessionSummary summaryFromBatch(
  Map<String, Object?> payload,
  DateTime received,
) {
  final session = payload['session']! as Map<String, Object?>;
  final dose = payload['dose']! as Map<String, Object?>;
  return SessionSummary(
    sessionId: session['id']! as int,
    memberKey: payload['memberKey']! as String,
    startedAt: session['startedAt']! as String,
    endedAt: session['endedAt'] as String?,
    gigTitle: session['gigTitle'] as String?,
    dosePercent: (dose['percent']! as num).toDouble(),
    receivedAt: received.toIso8601String(),
  );
}
