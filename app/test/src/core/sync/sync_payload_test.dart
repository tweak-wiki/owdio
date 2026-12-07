import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';
import 'package:owdio/src/core/sync/sync_payload.dart';

SessionBundle bundleOf(List<LevelSample> samples) => SessionBundle(
  session: Session(
    id: 7,
    startedAt: DateTime.utc(2026, 11, 30, 20),
    endedAt: DateTime.utc(2026, 11, 30, 20, 2),
    gigTitle: 'Friday set',
    scaleVersion: sessionScaleVersion,
  ),
  samples: samples,
  markers: const [
    SessionMarker(
      id: 1,
      sessionId: 7,
      offsetSeconds: 5,
      kind: 'route',
      detail: 'a → b',
    ),
  ],
);

LevelSample sample(int offset, double level, {double peak = 90}) => LevelSample(
  id: offset,
  sessionId: 7,
  offsetSeconds: offset,
  instantA: level,
  leq: level,
  peakC: peak,
  device: 'BluetoothHFP',
  ancMode: 'noiseCancellation',
  calibrated: true,
  offsetDb: 0,
);

void main() {
  group('buildSyncPayload', () {
    test('carries schema, session, dose, and metadata', () {
      final bundle = bundleOf([sample(0, 84), sample(1, 86)]);
      final payload = buildSyncPayload(
        bundle: bundle,
        stats: summarizeSession(bundle),
        orgId: 'acme',
        memberKey: 'm1',
      );

      expect(payload['schema'], 'owdio.sync/v1');
      expect(payload['orgId'], 'acme');
      expect(payload['session'], {
        'id': 7,
        'startedAt': '2026-11-30T20:00:00.000Z',
        'endedAt': '2026-11-30T20:02:00.000Z',
        'gigTitle': 'Friday set',
        'durationS': 120,
      });
      final dose = payload['dose']! as Map<String, Object?>;
      expect(dose['percent'], greaterThan(0));
      expect(dose['hse'], 'aboveUpper');
      expect(payload['device'], {
        'envelopes': ['BluetoothHFP / noiseCancellation'],
        'inputs': ['BluetoothHFP'],
      });
      expect(payload['calibration'], {
        'uncalibratedSeconds': 0,
        'totalSeconds': 2,
      });
    });

    test('buckets levels per minute with energy-mean Leq', () {
      final samples = [
        for (var i = 0; i < 90; i++) sample(i, 80),
      ];
      final bundle = bundleOf(samples);
      final payload = buildSyncPayload(
        bundle: bundle,
        stats: summarizeSession(bundle),
        orgId: 'acme',
        memberKey: 'm1',
      );

      final levels = payload['levels']! as List<Object?>;
      expect(levels, hasLength(2));
      final first = levels[0]! as Map<String, Object?>;
      expect(first['t'], '2026-11-30T20:00:00.000Z');
      expect(first['leq'], closeTo(80, 1e-9));
      expect(first['peak'], 90);
      expect(first['n'], 60);
      final second = levels[1]! as Map<String, Object?>;
      expect(second['t'], '2026-11-30T20:01:00.000Z');
      expect(second['n'], 30);
    });

    test('silence floors keep the payload JSON-safe', () {
      final bundle = bundleOf([
        sample(0, double.negativeInfinity, peak: double.negativeInfinity),
      ]);
      final payload = buildSyncPayload(
        bundle: bundle,
        stats: summarizeSession(bundle),
        orgId: 'acme',
        memberKey: 'm1',
      );

      final row =
          (payload['levels']! as List<Object?>).single! as Map<String, Object?>;
      expect(row['leq'], -120.0);
      expect(row['peak'], -120.0);
      expect(() => jsonEncode(payload), returnsNormally);
    });

    test('merges markers with derived crossings in time order', () {
      final samples = [
        for (var i = 0; i < 950; i++) sample(i, 100, peak: 110),
      ];
      final bundle = bundleOf(samples);
      final payload = buildSyncPayload(
        bundle: bundle,
        stats: summarizeSession(bundle),
        orgId: 'acme',
        memberKey: 'm1',
      );

      final events = payload['events']! as List<Object?>;
      final kinds = [
        for (final e in events) (e! as Map<String, Object?>)['kind'],
      ];
      expect(kinds, ['route', 'dose', 'dose']);
      final details = [
        for (final e in events) (e! as Map<String, Object?>)['detail'],
      ];
      expect(details[1], '50% of daily');
      expect(details[2], '100% of daily');
      final stamps = [
        for (final e in events) (e! as Map<String, Object?>)['t'],
      ];
      expect(stamps, orderedEquals([...stamps]..sort()));
    });

    test('peak events derive from hot seconds', () {
      final bundle = bundleOf([sample(0, 80, peak: 141.2)]);
      final payload = buildSyncPayload(
        bundle: bundle,
        stats: summarizeSession(bundle),
        orgId: 'acme',
        memberKey: 'm1',
      );

      final events = payload['events']! as List<Object?>;
      // Time-ordered: the offset-0 peak sorts before the offset-5 marker.
      expect(events, hasLength(2));
      final peak = events.first! as Map<String, Object?>;
      expect(peak['kind'], 'peak');
      expect(peak['detail'], '141.2 dB(C)');
    });

    test('key set is fixed and audio-free', () {
      final bundle = bundleOf([sample(0, 84)]);
      final payload = buildSyncPayload(
        bundle: bundle,
        stats: summarizeSession(bundle),
        orgId: 'acme',
        memberKey: 'm1',
      );

      final keys = <String>{};
      void collect(Object? value) {
        if (value is Map<String, Object?>) {
          for (final entry in value.entries) {
            keys.add(entry.key);
            collect(entry.value);
          }
        } else if (value is List<Object?>) {
          value.forEach(collect);
        }
      }

      collect(payload);
      expect(
        keys,
        {
          'schema',
          'orgId',
          'session',
          'dose',
          'levels',
          'events',
          'device',
          'calibration',
          'memberKey',
          'id',
          'startedAt',
          'endedAt',
          'gigTitle',
          'durationS',
          'percent',
          'hse',
          't',
          'leq',
          'peak',
          'n',
          'kind',
          'detail',
          'envelopes',
          'inputs',
          'uncalibratedSeconds',
          'totalSeconds',
        },
      );
      for (final key in keys) {
        expect(key.toLowerCase(), isNot(contains('audio')));
        expect(key.toLowerCase(), isNot(contains('pcm')));
      }
    });
  });
}
