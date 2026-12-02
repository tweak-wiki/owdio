import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/calibration/calibration_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  CalibrationState sampleState() {
    const buds = CalibrationKey(
      model: 'AirPods Pro 3',
      mode: AncMode.noiseCancellation,
    );
    return CalibrationState(active: buds)
      ..save(
        CalibrationRecord(
          offsetDb: 2.5,
          method: CalibrationMethod.acousticCalibrator,
          calibratedAt: DateTime.utc(2026, 3, 2, 1),
        ),
      )
      ..select(CalibrationKey.unknown)
      ..save(
        CalibrationRecord(
          offsetDb: -1,
          method: CalibrationMethod.manual,
          calibratedAt: DateTime.utc(2026, 4, 5, 6),
        ),
      )
      ..select(buds);
  }

  test('write then read round-trips records and active envelope', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await CalibrationStore.load();
    final state = sampleState();
    await store.write(state);

    final read = (await CalibrationStore.load()).read();
    expect(read.active, state.active);
    expect(read.records.length, 2);
    final record = read.records[state.active]!;
    expect(record.offsetDb, 2.5);
    expect(record.method, CalibrationMethod.acousticCalibrator);
    expect(record.calibratedAt, DateTime.utc(2026, 3, 2, 1));
    expect(read.records[CalibrationKey.unknown]!.offsetDb, -1);
  });

  test('empty prefs read as empty state', () async {
    SharedPreferences.setMockInitialValues({});
    final read = (await CalibrationStore.load()).read();
    expect(read.active, CalibrationKey.unknown);
    expect(read.records, isEmpty);
    expect(read.isActiveCalibrated, isFalse);
  });

  test('corrupt payloads read as empty state', () async {
    SharedPreferences.setMockInitialValues({
      'calibration.records.v1': 'not json{{{',
      'calibration.active.v1': '{"model": 42}',
    });
    final read = (await CalibrationStore.load()).read();
    expect(read.active, CalibrationKey.unknown);
    expect(read.records, isEmpty);
  });

  test('wrong-shaped JSON skips bad entries', () async {
    SharedPreferences.setMockInitialValues({
      'calibration.records.v1': '{"{}": 42, "not json": {"offsetDb": 1}}',
      'calibration.active.v1': '[1, 2]',
    });
    final read = (await CalibrationStore.load()).read();
    expect(read.active, CalibrationKey.unknown);
    expect(read.records, isEmpty);
  });
}
