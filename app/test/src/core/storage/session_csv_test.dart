import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_csv.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';

void main() {
  SessionBundle bundle() => SessionBundle(
    session: Session(
      id: 7,
      startedAt: DateTime.utc(2026, 11, 30, 20),
      endedAt: DateTime.utc(2026, 11, 30, 20, 0, 2),
      gigTitle: 'Friday, "headliner" set',
      calendarEventId: 'evt-9',
      scaleVersion: sessionScaleVersion,
    ),
    samples: [
      const LevelSample(
        id: 1,
        sessionId: 7,
        offsetSeconds: 0,
        instantA: 84.25,
        leq: 83,
        peakC: 95.5,
        device: 'BluetoothHFP',
        ancMode: 'noiseCancellation',
        calibrated: true,
        offsetDb: 2.5,
      ),
      const LevelSample(
        id: 2,
        sessionId: 7,
        offsetSeconds: 1,
        instantA: double.negativeInfinity,
        leq: double.negativeInfinity,
        peakC: double.negativeInfinity,
        device: 'BuiltInMic',
        ancMode: 'unknown',
        calibrated: false,
        offsetDb: 0,
      ),
    ],
    markers: const [
      SessionMarker(
        id: 1,
        sessionId: 7,
        offsetSeconds: 1,
        kind: 'route',
        detail: 'BluetoothHFP → BuiltInMic',
      ),
    ],
  );

  test('header carries disclaimer, gig tag, and metadata', () {
    final lines = sessionCsv(
      bundle(),
      summarizeSession(bundle()),
    ).split('\n');
    expect(lines[0], '# owdio session export v1');
    expect(
      lines[1],
      '# Indicative sound levels. Not IEC 61672 compliant.',
    );
    expect(lines[2], '# gig: "Friday, ""headliner"" set"');
    expect(
      lines[3],
      '# session: 7,2026-11-30T20:00:00.000Z,2026-11-30T20:00:02.000Z,2s',
    );
    expect(lines[4], '# scale: v2');
    expect(
      lines[5],
      '# envelopes: BluetoothHFP / noiseCancellation; '
      'BuiltInMic / unknown',
    );
    expect(lines[6], '# calibration: 1 uncalibrated seconds of 2');
    expect(lines[7], '# marker +1s route BluetoothHFP → BuiltInMic');
    expect(
      lines[8],
      'offset_s,timestamp,instant_db,leq_db,peak_db,'
      'input,anc_mode,calibrated,offset_db',
    );
  });

  test('rows carry one second each with absolute timestamps', () {
    final lines = sessionCsv(
      bundle(),
      summarizeSession(bundle()),
    ).split('\n');
    expect(
      lines[9],
      '0,2026-11-30T20:00:00.000Z,84.3,83.0,95.5,'
      'BluetoothHFP,noiseCancellation,true,2.50',
    );
    expect(
      lines[10],
      '1,2026-11-30T20:00:01.000Z,-inf,-inf,-inf,'
      'BuiltInMic,unknown,false,0.00',
    );
  });

  test('missing gig tag exports a dash', () {
    final ungigged = SessionBundle(
      session: Session(id: 1, startedAt: DateTime.utc(2026), scaleVersion: 1),
      samples: const [],
      markers: const [],
    );
    final lines = sessionCsv(
      ungigged,
      summarizeSession(ungigged),
    ).split('\n');
    expect(lines[2], '# gig: -');
    expect(lines[3], contains('open'));
    expect(
      lines[4],
      '# scale: v1 (predates the SPL scale fix; not comparable)',
    );
  });
}
