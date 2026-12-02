import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:owdio/src/core/calibration/calibration.dart';

part 'database.g.dart';

/// One meter session: levels only, never audio.
class Sessions extends Table {
  /// Row id.
  IntColumn get id => integer().autoIncrement()();

  /// Wall-clock start.
  DateTimeColumn get startedAt => dateTime()();

  /// Wall-clock end; null while recording.
  DateTimeColumn get endedAt => dateTime().nullable()();

  /// Gig tag: calendar event title or a hand-entered label.
  TextColumn get gigTitle => text().nullable()();

  /// Linked calendar event id, if any.
  TextColumn get calendarEventId => text().nullable()();
}

/// One derived-level row per recorded second. No audio, ever.
class LevelSamples extends Table {
  /// Row id.
  IntColumn get id => integer().autoIncrement()();

  /// Owning session.
  IntColumn get sessionId => integer().references(Sessions, #id)();

  /// Seconds since the session start.
  IntColumn get offsetSeconds => integer()();

  /// Instant A-weighted level that second.
  RealColumn get instantA => real()();

  /// Rolling Leq that second.
  RealColumn get leq => real()();

  /// Held C-weighted peak that second.
  RealColumn get peakC => real()();

  /// Input port observed that second, e.g. `BluetoothHFP`.
  TextColumn get device => text()();

  /// [AncMode] name active that second.
  TextColumn get ancMode => text()();

  /// Whether an envelope offset applied that second.
  BoolColumn get calibrated => boolean()();

  /// Offset applied that second, 0 when uncalibrated.
  RealColumn get offsetDb => real()();
}

/// Route/envelope crossings inside a session.
class SessionMarkers extends Table {
  /// Row id.
  IntColumn get id => integer().autoIncrement()();

  /// Owning session.
  IntColumn get sessionId => integer().references(Sessions, #id)();

  /// Seconds since the session start.
  IntColumn get offsetSeconds => integer()();

  /// `route` or `envelope`.
  TextColumn get kind => text()();

  /// Human detail, e.g. `a → b` or the envelope label.
  TextColumn get detail => text()();
}

/// On-device level database; the only store sessions ever touch.
@DriftDatabase(tables: [Sessions, LevelSamples, SessionMarkers])
class AppDatabase extends _$AppDatabase {
  /// Opens the on-device database.
  AppDatabase() : super(driftDatabase(name: 'owdio'));

  /// Opens [e] instead (in-memory in tests).
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;
}
