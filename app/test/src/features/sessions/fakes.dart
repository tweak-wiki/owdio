import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';

/// In-memory [SessionRepository] for view tests.
class FakeSessionRepository implements SessionRepository {
  int _nextId = 1;
  int _nextSampleId = 1;
  int _nextMarkerId = 1;
  final Map<int, Session> sessions = {};
  final Map<int, List<LevelSample>> samples = {};
  final Map<int, List<SessionMarker>> markers = {};

  /// Reported by [storageStats].
  StorageStats stats = const StorageStats(totalBytes: 0, sampleCounts: {});

  /// Seeds one ended session with two samples; returns its id.
  int seedEnded({String? gigTitle, int scaleVersion = sessionScaleVersion}) {
    final id = _nextId++;
    sessions[id] = Session(
      id: id,
      startedAt: DateTime.utc(2026, 11, 30, 20),
      endedAt: DateTime.utc(2026, 11, 30, 20, 0, 2),
      gigTitle: gigTitle,
      scaleVersion: scaleVersion,
    );
    samples[id] = [
      _sample(id, 0, 84),
      _sample(id, 1, 86),
    ];
    markers[id] = [
      SessionMarker(
        id: _nextMarkerId++,
        sessionId: id,
        offsetSeconds: 1,
        kind: 'route',
        detail: 'a → b',
      ),
    ];
    return id;
  }

  LevelSample _sample(int sessionId, int offset, double level) => LevelSample(
    id: _nextSampleId++,
    sessionId: sessionId,
    offsetSeconds: offset,
    instantA: level,
    leq: level - 1,
    peakC: level + 6,
    device: 'BluetoothHFP',
    ancMode: 'noiseCancellation',
    calibrated: true,
    offsetDb: 2.5,
  );

  @override
  Future<int> startSession({required DateTime startedAt}) async {
    final id = _nextId++;
    sessions[id] = Session(
      id: id,
      startedAt: startedAt,
      scaleVersion: sessionScaleVersion,
    );
    samples[id] = [];
    markers[id] = [];
    return id;
  }

  @override
  Future<void> appendSamples(
    int sessionId,
    List<LevelSamplesCompanion> rows,
  ) async {
    for (final row in rows) {
      samples[sessionId]!.add(
        LevelSample(
          id: _nextSampleId++,
          sessionId: sessionId,
          offsetSeconds: row.offsetSeconds.value,
          instantA: row.instantA.value,
          leq: row.leq.value,
          peakC: row.peakC.value,
          device: row.device.value,
          ancMode: row.ancMode.value,
          calibrated: row.calibrated.value,
          offsetDb: row.offsetDb.value,
        ),
      );
    }
  }

  @override
  Future<void> addMarker({
    required int sessionId,
    required int offsetSeconds,
    required String kind,
    required String detail,
  }) async {
    markers[sessionId]!.add(
      SessionMarker(
        id: _nextMarkerId++,
        sessionId: sessionId,
        offsetSeconds: offsetSeconds,
        kind: kind,
        detail: detail,
      ),
    );
  }

  @override
  Future<void> endSession(int id, DateTime endedAt) async {
    final session = sessions[id]!;
    sessions[id] = Session(
      id: id,
      startedAt: session.startedAt,
      endedAt: endedAt,
      gigTitle: session.gigTitle,
      calendarEventId: session.calendarEventId,
      scaleVersion: session.scaleVersion,
    );
  }

  @override
  Future<void> setGig(int id, {String? title, String? calendarEventId}) async {
    final session = sessions[id]!;
    sessions[id] = Session(
      id: id,
      startedAt: session.startedAt,
      endedAt: session.endedAt,
      gigTitle: title,
      calendarEventId: calendarEventId,
      scaleVersion: session.scaleVersion,
    );
  }

  @override
  Future<List<Session>> sessionsNewestFirst() async =>
      sessions.values.toList().reversed.toList();

  @override
  Future<SessionBundle?> sessionBundle(int id) async {
    final session = sessions[id];
    if (session == null) {
      return null;
    }
    return SessionBundle(
      session: session,
      samples: samples[id]!,
      markers: markers[id]!,
    );
  }

  @override
  Future<void> deleteSession(int id) async {
    sessions.remove(id);
    samples.remove(id);
    markers.remove(id);
  }

  @override
  Future<StorageStats> storageStats() async => stats;
}

/// Scriptable [CalendarService] for view tests.
class FakeCalendarService implements CalendarService {
  /// Whether [requestAccess] grants.
  bool access = true;

  /// Events returned by [upcomingEvents].
  List<GigEvent> events = const [];

  /// Whether access was requested.
  bool requested = false;

  @override
  Future<bool> requestAccess() async {
    requested = true;
    return access;
  }

  @override
  Future<List<GigEvent>> upcomingEvents({
    required DateTime from,
    required DateTime to,
  }) async => access ? events : [];
}
