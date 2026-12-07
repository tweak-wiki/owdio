import 'package:drift/drift.dart';
import 'package:owdio/src/core/storage/database.dart';

/// One session with its samples and markers.
class SessionBundle {
  /// Creates a bundle of [session] with [samples] and [markers].
  const SessionBundle({
    required this.session,
    required this.samples,
    required this.markers,
  });

  /// The session row.
  final Session session;

  /// Per-second levels, oldest first.
  final List<LevelSample> samples;

  /// Route/envelope crossings, oldest first.
  final List<SessionMarker> markers;
}

/// Local storage usage for the cap UI.
class StorageStats {
  /// Creates usage of [totalBytes] with per-session [sampleCounts].
  const StorageStats({required this.totalBytes, required this.sampleCounts});

  /// Database file size in bytes.
  final int totalBytes;

  /// Sample rows per session id.
  final Map<int, int> sampleCounts;
}

/// Session persistence. Levels and metadata only; audio never reaches here.
abstract class SessionRepository {
  /// Opens a session starting at [startedAt]; returns its id.
  Future<int> startSession({required DateTime startedAt});

  /// Appends per-second [samples] to [sessionId].
  Future<void> appendSamples(
    int sessionId,
    List<LevelSamplesCompanion> samples,
  );

  /// Records a route/envelope [kind] crossing with [detail].
  Future<void> addMarker({
    required int sessionId,
    required int offsetSeconds,
    required String kind,
    required String detail,
  });

  /// Closes the session at [endedAt] (open sessions read as recording).
  Future<void> endSession(int id, DateTime endedAt);

  /// Tags the session with a gig [title] and optional [calendarEventId].
  Future<void> setGig(int id, {String? title, String? calendarEventId});

  /// All sessions, newest first.
  Future<List<Session>> sessionsNewestFirst();

  /// Session plus samples and markers, or null when [id] is unknown.
  Future<SessionBundle?> sessionBundle(int id);

  /// Deletes the session, its samples, and its markers. Never automatic —
  /// the user deletes explicitly.
  Future<void> deleteSession(int id);

  /// Database size plus per-session sample counts.
  Future<StorageStats> storageStats();
}

/// Drift-backed [SessionRepository].
class DriftSessionRepository implements SessionRepository {
  /// Wraps [db].
  DriftSessionRepository(this.db);

  /// The level database.
  final AppDatabase db;

  Future<int> startSession({required DateTime startedAt}) => db
      .into(db.sessions)
      .insert(
        SessionsCompanion.insert(
          startedAt: startedAt,
          scaleVersion: const Value(sessionScaleVersion),
        ),
      );

  @override
  Future<void> appendSamples(
    int sessionId,
    List<LevelSamplesCompanion> samples,
  ) async {
    if (samples.isEmpty) {
      return;
    }
    await db.batch(
      (batch) => batch.insertAll(db.levelSamples, samples),
    );
  }

  @override
  Future<void> addMarker({
    required int sessionId,
    required int offsetSeconds,
    required String kind,
    required String detail,
  }) => db
      .into(db.sessionMarkers)
      .insert(
        SessionMarkersCompanion.insert(
          sessionId: sessionId,
          offsetSeconds: offsetSeconds,
          kind: kind,
          detail: detail,
        ),
      );

  @override
  Future<void> endSession(int id, DateTime endedAt) =>
      (db.update(db.sessions)..where((s) => s.id.equals(id))).write(
        SessionsCompanion(endedAt: Value(endedAt)),
      );

  @override
  Future<void> setGig(int id, {String? title, String? calendarEventId}) =>
      (db.update(db.sessions)..where((s) => s.id.equals(id))).write(
        SessionsCompanion(
          gigTitle: Value(title),
          calendarEventId: Value(calendarEventId),
        ),
      );

  @override
  Future<List<Session>> sessionsNewestFirst() => (db.select(
    db.sessions,
  )..orderBy([(s) => OrderingTerm.desc(s.startedAt)])).get();

  @override
  Future<SessionBundle?> sessionBundle(int id) async {
    final session = await (db.select(
      db.sessions,
    )..where((s) => s.id.equals(id))).getSingleOrNull();
    if (session == null) {
      return null;
    }
    final samples =
        await (db.select(db.levelSamples)
              ..where((s) => s.sessionId.equals(id))
              ..orderBy([(s) => OrderingTerm.asc(s.offsetSeconds)]))
            .get();
    final markers =
        await (db.select(db.sessionMarkers)
              ..where((m) => m.sessionId.equals(id))
              ..orderBy([(m) => OrderingTerm.asc(m.offsetSeconds)]))
            .get();
    return SessionBundle(session: session, samples: samples, markers: markers);
  }

  @override
  Future<void> deleteSession(int id) => db.transaction(() async {
    await (db.delete(
      db.sessionMarkers,
    )..where((m) => m.sessionId.equals(id))).go();
    await (db.delete(
      db.levelSamples,
    )..where((s) => s.sessionId.equals(id))).go();
    await (db.delete(db.sessions)..where((s) => s.id.equals(id))).go();
  });

  @override
  Future<StorageStats> storageStats() async {
    final pages = await db
        .customSelect('PRAGMA page_count')
        .map((row) => row.read<int>('page_count'))
        .getSingle();
    final size = await db
        .customSelect('PRAGMA page_size')
        .map((row) => row.read<int>('page_size'))
        .getSingle();
    final count = db.levelSamples.id.count();
    final rows =
        await (db.selectOnly(db.levelSamples)
              ..addColumns([db.levelSamples.sessionId, count])
              ..groupBy([db.levelSamples.sessionId]))
            .get();
    return StorageStats(
      totalBytes: pages * size,
      sampleCounts: {
        for (final row in rows)
          row.read(db.levelSamples.sessionId)!: row.read(count)!,
      },
    );
  }
}
