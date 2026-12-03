import 'package:owdio_server/src/sync_validation.dart';
import 'package:test/test.dart';

Map<String, Object?> validPayload() => {
  'schema': 'owdio.sync/v1',
  'orgId': 'acme',
  'memberKey': 'member-1',
  'session': {
    'id': 7,
    'startedAt': '2026-11-30T20:00:00.000Z',
    'endedAt': '2026-11-30T20:01:00.000Z',
    'gigTitle': 'Friday set',
    'durationS': 60,
  },
  'dose': {'percent': 12.5, 'hse': 'between'},
  'levels': [
    {'t': '2026-11-30T20:00:00.000Z', 'leq': 84.2, 'peak': 95.5, 'n': 60},
  ],
  'events': [
    {'t': '2026-11-30T20:00:30.000Z', 'kind': 'route', 'detail': 'a → b'},
  ],
  'device': {
    'envelopes': ['BluetoothHFP / noiseCancellation'],
    'inputs': ['BluetoothHFP'],
  },
  'calibration': {'uncalibratedSeconds': 0, 'totalSeconds': 60},
};

void main() {
  group('validateSyncPayload', () {
    test('accepts a well-formed payload', () {
      expect(validateSyncPayload(validPayload()), isNull);
    });

    test('rejects non-objects and unknown fields', () {
      expect(validateSyncPayload(null), isNotNull);
      expect(validateSyncPayload([]), isNotNull);
      expect(
        validateSyncPayload({...validPayload(), 'extra': 1}),
        contains('unknown field'),
      );
    });

    test('rejects bad schema and org', () {
      expect(
        validateSyncPayload({...validPayload(), 'schema': 'v0'}),
        contains('schema'),
      );
      expect(
        validateSyncPayload({...validPayload(), 'orgId': ''}),
        contains('orgId'),
      );
    });

    test('rejects malformed sections', () {
      Map<String, Object?> withSession(Object? session) => {
        ...validPayload(),
        'session': session,
      };
      expect(validateSyncPayload(withSession(null)), contains('session'));
      expect(
        validateSyncPayload(
          withSession({
            'id': '7',
            'startedAt': 'x',
            'endedAt': null,
            'gigTitle': null,
            'durationS': -1,
          }),
        ),
        isNotNull,
      );
      expect(
        validateSyncPayload({
          ...validPayload(),
          'dose': {'percent': -1},
        }),
        isNotNull,
      );
      expect(
        validateSyncPayload({...validPayload(), 'levels': 'nope'}),
        contains('array'),
      );
      expect(
        validateSyncPayload({
          ...validPayload(),
          'events': [42],
        }),
        isNotNull,
      );
      expect(
        validateSyncPayload({...validPayload(), 'device': <String, Object?>{}}),
        isNotNull,
      );
      expect(
        validateSyncPayload({...validPayload(), 'calibration': <Object?>[]}),
        isNotNull,
      );
    });

    test('rejects oversized arrays', () {
      final levels = List.generate(
        maxSyncLevels + 1,
        (_) => {'t': '2026-11-30T20:00:00.000Z', 'leq': 80, 'peak': 80, 'n': 1},
      );
      expect(
        validateSyncPayload({...validPayload(), 'levels': levels}),
        contains('too many'),
      );
    });

    test('rejects audio-shaped keys anywhere', () {
      for (final key in ['audio', 'pcmBlob', 'WAVEFORM', 'recording']) {
        expect(
          validateSyncPayload({
            ...validPayload(),
            key: [0, 1],
          }),
          contains('audio-shaped'),
          reason: key,
        );
      }
      final nested = validPayload();
      (nested['dose']! as Map<String, Object?>)['pcm'] = 1;
      expect(validateSyncPayload(nested), contains('audio-shaped'));

      final deep = validPayload();
      ((deep['levels']! as List).single as Map<String, Object?>)['m4a'] = 'x';
      expect(validateSyncPayload(deep), contains('audio-shaped'));
    });
  });

  group('findAudioKey', () {
    test('finds nothing in clean shapes', () {
      expect(findAudioKey(validPayload()), isNull);
      expect(findAudioKey(null), isNull);
      expect(findAudioKey([1, 'two']), isNull);
    });
  });
}
