import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:owdio_server/src/console_store.dart';
import 'package:postgres/postgres.dart';

/// Linked social-identity persistence.
abstract class IdentityStore {
  /// Links [memberKey] to ([provider], [subject]).
  /// Returns the identity's history token (stable per identity).
  Future<String> link({
    required String provider,
    required String subject,
    required String memberKey,
  });

  /// Removes [memberKey]'s link to [provider]. Idempotent.
  Future<void> unlink({required String provider, required String memberKey});

  /// Member keys linked to ([provider], [subject]).
  Future<List<String>> memberKeys({
    required String provider,
    required String subject,
  });

  /// Identity for a history [token], or null.
  Future<({String provider, String subject})?> identityFor(String token);

  /// Session summaries for [memberKeys], newest first.
  Future<List<SessionSummary>> historyFor(List<String> memberKeys);
}

/// Postgres-backed [IdentityStore].
class PostgresIdentityStore implements IdentityStore {
  /// Wraps [connection].
  PostgresIdentityStore(this.connection);

  /// Opens from `DATABASE_URL` (or a local-dev default).
  static Future<PostgresIdentityStore> openFromEnv() async {
    final url =
        Platform.environment['DATABASE_URL'] ??
        'postgres://owdio:owdio@localhost:5432/owdio?sslmode=disable';
    return PostgresIdentityStore(await Connection.openFromUrl(url));
  }

  /// Database connection.
  final Connection connection;

  @override
  Future<String> link({
    required String provider,
    required String subject,
    required String memberKey,
  }) async {
    final existing = await connection.execute(
      Sql(
        'SELECT link_token FROM identities '
        r'WHERE provider = $1 AND subject = $2 LIMIT 1',
      ),
      parameters: [provider, subject],
    );
    final token = existing.isEmpty ? _token(32) : existing.single[0]! as String;
    await connection.execute(
      Sql(
        'INSERT INTO identities (provider, subject, member_key, link_token) '
        r'VALUES ($1, $2, $3, $4) ON CONFLICT DO NOTHING',
      ),
      parameters: [provider, subject, memberKey, token],
    );
    return token;
  }

  @override
  Future<void> unlink({
    required String provider,
    required String memberKey,
  }) async {
    await connection.execute(
      Sql(r'DELETE FROM identities WHERE provider = $1 AND member_key = $2'),
      parameters: [provider, memberKey],
    );
  }

  @override
  Future<List<String>> memberKeys({
    required String provider,
    required String subject,
  }) async {
    final rows = await connection.execute(
      Sql(
        'SELECT member_key FROM identities '
        r'WHERE provider = $1 AND subject = $2 ORDER BY member_key',
      ),
      parameters: [provider, subject],
    );
    return [for (final row in rows) row[0]! as String];
  }

  @override
  Future<({String provider, String subject})?> identityFor(String token) async {
    final rows = await connection.execute(
      Sql(
        'SELECT provider, subject FROM identities '
        r'WHERE link_token = $1 LIMIT 1',
      ),
      parameters: [token],
    );
    if (rows.isEmpty) {
      return null;
    }
    return (
      provider: rows.single[0]! as String,
      subject: rows.single[1]! as String,
    );
  }

  @override
  Future<List<SessionSummary>> historyFor(List<String> memberKeys) async {
    if (memberKeys.isEmpty) {
      return [];
    }
    final rows = await connection.execute(
      Sql(
        r'''
SELECT payload, received_at FROM sync_batches
WHERE payload ->> 'memberKey' = ANY ($1)
ORDER BY received_at DESC LIMIT 500''',
      ),
      parameters: [
        TypedValue(Type.textArray, memberKeys),
      ],
    );
    return [
      for (final row in rows)
        summaryFromBatch(
          jsonDecode(row[0]! as String) as Map<String, Object?>,
          (row[1]! as DateTime).toUtc(),
        ),
    ];
  }

  static String _token(int hexChars) {
    const hex = '0123456789abcdef';
    final random = Random.secure();
    return String.fromCharCodes([
      for (var i = 0; i < hexChars; i++)
        hex.codeUnitAt(random.nextInt(hex.length)),
    ]);
  }
}
