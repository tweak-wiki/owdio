import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart';

/// One validated upload batch.
class SyncBatch {
  /// Creates a batch of [payload] for [orgId]/[sessionId].
  const SyncBatch({
    required this.orgId,
    required this.sessionId,
    required this.payload,
  });

  /// Receiving org.
  final String orgId;

  /// Client session id (unique per device, not globally — #21 adds identity).
  final int sessionId;

  /// Validated payload.
  final Map<String, Object?> payload;
}

/// Stores [batch]; latest row per (org, session) wins downstream.
typedef SyncStore = Future<void> Function(SyncBatch batch);

/// Postgres-backed batch storage.
class PostgresSyncStore {
  /// Wraps [connection].
  PostgresSyncStore(this.connection);

  /// Opens from `DATABASE_URL` (or a local-dev default).
  static Future<PostgresSyncStore> openFromEnv() async {
    final url =
        Platform.environment['DATABASE_URL'] ??
        'postgres://owdio:owdio@localhost:5432/owdio?sslmode=disable';
    return PostgresSyncStore(await Connection.openFromUrl(url));
  }

  /// Database connection.
  final Connection connection;

  /// Inserts [batch] into `sync_batches`.
  Future<void> saveBatch(SyncBatch batch) => connection.execute(
    Sql(
      'INSERT INTO sync_batches (org_id, session_id, payload) '
      r'VALUES ($1, $2, $3)',
    ),
    parameters: [
      batch.orgId,
      batch.sessionId,
      jsonEncode(batch.payload),
    ],
  );
}

/// Lazily opened production store for the route glue.
Future<PostgresSyncStore>? _prod;

/// Production store saver (route glue only; tests inject fakes).
Future<SyncStore> get prodStore async =>
    (await (_prod ??= PostgresSyncStore.openFromEnv())).saveBatch;
