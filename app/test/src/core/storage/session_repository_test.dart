import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';

DriftSessionRepository memoryRepo() {
  final db = AppDatabase.forTesting(
    DatabaseConnection(NativeDatabase.memory()),
  );
  addTearDown(db.close);
  return DriftSessionRepository(db);
}

LevelSamplesCompanion sample(int sessionId, int offset) =>
    LevelSamplesCompanion.insert(
      sessionId: sessionId,
      offsetSeconds: offset,
      instantA: 80.0 + offset,
      leq: 79,
      peakC: 90,
      device: 'BluetoothHFP',
      ancMode: 'noiseCancellation',
      calibrated: true,
      offsetDb: 2.5,
    );

void main() {
  test('start/append/markers/end round-trips a bundle', () async {
    final repo = memoryRepo();
    final started = DateTime.utc(2026, 11, 30, 20);
    final id = await repo.startSession(startedAt: started);
    await repo.appendSamples(id, [sample(id, 0), sample(id, 1)]);
    await repo.addMarker(
      sessionId: id,
      offsetSeconds: 1,
      kind: 'route',
      detail: 'a → b',
    );
    await repo.endSession(id, started.add(const Duration(seconds: 2)));

    final bundle = (await repo.sessionBundle(id))!;
    // drift returns local-zone datetimes; the instant is what matters.
    expect(bundle.session.startedAt.toUtc(), started);
    expect(
      bundle.session.endedAt!.toUtc(),
      started.add(const Duration(seconds: 2)),
    );
    expect(bundle.samples.map((s) => s.offsetSeconds), [0, 1]);
    expect(bundle.samples.first.instantA, 80);
    expect(bundle.samples.first.device, 'BluetoothHFP');
    expect(bundle.markers.single.kind, 'route');
  });

  test('unknown bundle id returns null', () async {
    expect(await memoryRepo().sessionBundle(999), isNull);
  });

  test('appending nothing is a no-op', () async {
    final repo = memoryRepo();
    final id = await repo.startSession(startedAt: DateTime.utc(2026));
    await repo.appendSamples(id, []);
    expect((await repo.sessionBundle(id))!.samples, isEmpty);
  });

  test('setGig tags and clears', () async {
    final repo = memoryRepo();
    final id = await repo.startSession(startedAt: DateTime.utc(2026));
    await repo.setGig(id, title: 'Friday set', calendarEventId: 'evt-1');
    var bundle = (await repo.sessionBundle(id))!;
    expect(bundle.session.gigTitle, 'Friday set');
    expect(bundle.session.calendarEventId, 'evt-1');

    await repo.setGig(id);
    bundle = (await repo.sessionBundle(id))!;
    expect(bundle.session.gigTitle, isNull);
    expect(bundle.session.calendarEventId, isNull);
  });

  test('sessions list newest first', () async {
    final repo = memoryRepo();
    final first = await repo.startSession(startedAt: DateTime.utc(2026));
    final second = await repo.startSession(startedAt: DateTime.utc(2026, 2));
    final sessions = await repo.sessionsNewestFirst();
    expect(sessions.map((s) => s.id), [second, first]);
  });

  test('delete removes the session, samples, and markers', () async {
    final repo = memoryRepo();
    final id = await repo.startSession(startedAt: DateTime.utc(2026));
    await repo.appendSamples(id, [sample(id, 0)]);
    await repo.addMarker(
      sessionId: id,
      offsetSeconds: 0,
      kind: 'route',
      detail: 'x',
    );
    await repo.deleteSession(id);

    expect(await repo.sessionBundle(id), isNull);
    expect(await repo.sessionsNewestFirst(), isEmpty);
    expect((await repo.storageStats()).sampleCounts, isEmpty);
  });

  test('storage stats report size and per-session counts', () async {
    final repo = memoryRepo();
    final a = await repo.startSession(startedAt: DateTime.utc(2026));
    final b = await repo.startSession(startedAt: DateTime.utc(2026, 1, 2));
    await repo.appendSamples(a, [sample(a, 0), sample(a, 1)]);
    await repo.appendSamples(b, [sample(b, 0)]);

    final stats = await repo.storageStats();
    expect(stats.totalBytes, greaterThan(0));
    expect(stats.sampleCounts, {a: 2, b: 1});
  });
}
