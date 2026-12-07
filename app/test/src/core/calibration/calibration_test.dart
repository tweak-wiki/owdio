import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';

void main() {
  group('clampCalibrationOffset', () {
    test('passes through in-range offsets', () {
      expect(clampCalibrationOffset(2.5), 2.5);
      expect(clampCalibrationOffset(-20), -20);
      expect(clampCalibrationOffset(20), 20);
      expect(clampCalibrationOffset(134), 134);
    });

    test('clamps beyond −20…+150 dB', () {
      expect(clampCalibrationOffset(150.1), 150);
      expect(clampCalibrationOffset(999), 150);
      expect(clampCalibrationOffset(-20.1), -20);
      expect(clampCalibrationOffset(-99), -20);
    });
  });

  group('calibrationOffsetFor', () {
    test('maps measured onto reference', () {
      expect(
        calibrationOffsetFor(measuredDb: 91.5, referenceDb: 94),
        closeTo(2.5, 1e-9),
      );
    });

    test('keeps guided sensitivity offsets, clamps unphysical gaps', () {
      expect(
        calibrationOffsetFor(measuredDb: -40, referenceDb: 94),
        closeTo(134, 1e-9),
      );
      expect(calibrationOffsetFor(measuredDb: -100, referenceDb: 94), 150);
      expect(calibrationOffsetFor(measuredDb: 130, referenceDb: 94), -20);
    });
  });

  group('stableMean', () {
    test('returns the mean of a stable series', () {
      expect(
        stableMean([93.8, 94.2, 94.0, 93.9, 94.1]),
        closeTo(94, 1e-9),
      );
    });

    test('rejects empty, non-finite, and drifting series', () {
      expect(stableMean([]), isNull);
      expect(stableMean([94, double.infinity]), isNull);
      expect(stableMean([94, double.nan]), isNull);
      expect(stableMean([93, 95.5]), isNull);
    });

    test('accepts spread exactly at tolerance', () {
      expect(stableMean([93.5, 94.5], toleranceDb: 1), 94);
    });
  });

  group('AncMode', () {
    test('round-trips through name', () {
      for (final mode in AncMode.values) {
        expect(AncMode.parse(mode.name), mode);
      }
    });

    test('unknown input parses as unknown', () {
      expect(AncMode.parse(null), AncMode.unknown);
      expect(AncMode.parse('beamforming'), AncMode.unknown);
    });

    test('every mode has a label', () {
      for (final mode in AncMode.values) {
        expect(mode.label, isNotEmpty);
      }
    });
  });

  group('CalibrationKey', () {
    test('labels combine model and mode', () {
      expect(
        const CalibrationKey(
          model: 'AirPods Pro 3',
          mode: AncMode.noiseCancellation,
        ).label,
        'AirPods Pro 3 / Noise cancelling',
      );
      expect(
        const CalibrationKey(model: 'USB mic').label,
        'USB mic',
      );
      expect(
        const CalibrationKey(
          model: '',
          mode: AncMode.transparency,
        ).label,
        'Transparency',
      );
      expect(CalibrationKey.unknown.label, 'Unknown device');
    });

    test('value equality and JSON round-trip', () {
      const key = CalibrationKey(
        model: 'AirPods Pro 3',
        mode: AncMode.adaptive,
      );
      expect(
        key,
        const CalibrationKey(model: 'AirPods Pro 3', mode: AncMode.adaptive),
      );
      expect(key.hashCode, CalibrationKey.fromJson(key.toJson()).hashCode);
      expect(CalibrationKey.fromJson(key.toJson()), key);
      expect(
        key,
        isNot(const CalibrationKey(model: 'AirPods Pro 3')),
      );
      expect(key.toString(), contains('AirPods Pro 3'));
    });

    test('fromJson trims and defaults', () {
      expect(
        CalibrationKey.fromJson(const {'model': '  buds  '}),
        const CalibrationKey(model: 'buds'),
      );
      expect(CalibrationKey.fromJson(const {}), CalibrationKey.unknown);
    });
  });

  group('CalibrationMethod', () {
    test('round-trips through name', () {
      for (final method in CalibrationMethod.values) {
        expect(CalibrationMethod.parse(method.name), method);
      }
    });

    test('unknown input parses as manual', () {
      expect(CalibrationMethod.parse(null), CalibrationMethod.manual);
      expect(CalibrationMethod.parse('auto'), CalibrationMethod.manual);
    });

    test('every method has a label', () {
      for (final method in CalibrationMethod.values) {
        expect(method.label, isNotEmpty);
      }
    });
  });

  group('CalibrationRecord', () {
    test('constructor clamps the offset', () {
      final hot = CalibrationRecord(
        offsetDb: 420,
        method: CalibrationMethod.manual,
        calibratedAt: DateTime.utc(2026),
      );
      expect(hot.offsetDb, 150);
      final quiet = CalibrationRecord(
        offsetDb: -42,
        method: CalibrationMethod.manual,
        calibratedAt: DateTime.utc(2026),
      );
      expect(quiet.offsetDb, -20);
    });

    test('expiry trips at 12 months', () {
      final record = CalibrationRecord(
        offsetDb: 0,
        method: CalibrationMethod.referenceMeter,
        calibratedAt: DateTime.utc(2025),
      );
      expect(record.isExpired(DateTime.utc(2025, 6)), isFalse);
      expect(record.isExpired(DateTime.utc(2026)), isTrue);
    });

    test('JSON round-trip', () {
      final record = CalibrationRecord(
        offsetDb: -3.25,
        method: CalibrationMethod.acousticCalibrator,
        calibratedAt: DateTime.utc(2026, 5, 4, 3, 2, 1),
      );
      final decoded = CalibrationRecord.fromJson(record.toJson());
      expect(decoded.offsetDb, record.offsetDb);
      expect(decoded.method, record.method);
      expect(decoded.calibratedAt, record.calibratedAt);
    });

    test('fromJson tolerates missing fields', () {
      final decoded = CalibrationRecord.fromJson(const {});
      expect(decoded.offsetDb, 0);
      expect(decoded.method, CalibrationMethod.manual);
    });

    test('fromJson falls back to epoch on garbage dates', () {
      final decoded = CalibrationRecord.fromJson(
        const {'calibratedAt': 'not-a-date'},
      );
      expect(
        decoded.calibratedAt,
        DateTime.fromMillisecondsSinceEpoch(0),
      );
    });
  });

  group('CalibrationState', () {
    CalibrationRecord record(double offset) => CalibrationRecord(
      offsetDb: offset,
      method: CalibrationMethod.manual,
      calibratedAt: DateTime.utc(2026),
    );

    test('fresh state is uncalibrated at 0 dB', () {
      final state = CalibrationState();
      expect(state.active, CalibrationKey.unknown);
      expect(state.isActiveCalibrated, isFalse);
      expect(state.activeOffset, 0);
      expect(state.activeRecord, isNull);
      expect(state.isActiveExpired(DateTime.utc(2027)), isFalse);
    });

    test('save and envelope switch', () {
      const buds = CalibrationKey(
        model: 'buds',
        mode: AncMode.noiseCancellation,
      );
      final state = CalibrationState()..save(record(2.5));
      expect(state.isActiveCalibrated, isTrue);
      expect(state.activeOffset, 2.5);

      // Switching to an envelope with no record reports uncalibrated
      // and drops back to 0 dB.
      expect(state.select(buds), isTrue);
      expect(state.isActiveCalibrated, isFalse);
      expect(state.activeOffset, 0);

      state.save(record(-4));
      expect(state.select(CalibrationKey.unknown), isFalse);
      expect(state.activeOffset, 2.5);
      expect(state.select(buds), isFalse);
      expect(state.activeOffset, -4);
    });

    test('expiry follows the active record', () {
      final state = CalibrationState(
        records: {
          CalibrationKey.unknown: CalibrationRecord(
            offsetDb: 1,
            method: CalibrationMethod.acousticCalibrator,
            calibratedAt: DateTime.utc(2020),
          ),
        },
      );
      expect(state.isActiveCalibrated, isTrue);
      expect(state.isActiveExpired(DateTime.utc(2026)), isTrue);
    });
  });
}
