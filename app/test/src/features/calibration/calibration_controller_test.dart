import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/calibration/calibration_store.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixedNow = DateTime.utc(2026, 11, 30, 12);
  const buds = CalibrationKey(
    model: 'buds',
    mode: AncMode.noiseCancellation,
  );

  CalibrationController memoryController() =>
      CalibrationController(clock: () => fixedNow);

  test('load restores persisted state and notifies', () async {
    SharedPreferences.setMockInitialValues({});
    final stored = CalibrationState(active: buds)
      ..save(
        CalibrationRecord(
          offsetDb: 3,
          method: CalibrationMethod.referenceMeter,
          calibratedAt: fixedNow,
        ),
      );
    final store = await CalibrationStore.load();
    await store.write(stored);

    final controller = CalibrationController(
      store: await CalibrationStore.load(),
      clock: () => fixedNow,
    );
    addTearDown(controller.dispose);
    var notified = false;
    controller.addListener(() => notified = true);
    await controller.load();

    expect(controller.state.active, buds);
    expect(controller.state.activeOffset, 3);
    expect(notified, isTrue);
  });

  test('load without a store is a no-op', () async {
    final controller = memoryController();
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.state.isActiveCalibrated, isFalse);
  });

  test('selectEnvelope switches, persists, and notifies', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = CalibrationController(
      store: await CalibrationStore.load(),
      clock: () => fixedNow,
    );
    addTearDown(controller.dispose);
    var notified = false;
    controller.addListener(() => notified = true);

    await controller.selectEnvelope(buds);
    expect(controller.state.active, buds);
    expect(notified, isTrue);

    final reread = (await CalibrationStore.load()).read();
    expect(reread.active, buds);
  });

  test('saveManual clamps, stamps the clock, and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = CalibrationController(
      store: await CalibrationStore.load(),
      clock: () => fixedNow,
    );
    addTearDown(controller.dispose);

    await controller.saveManual(999);
    final record = controller.state.activeRecord!;
    expect(record.offsetDb, 150);
    expect(record.method, CalibrationMethod.manual);
    expect(record.calibratedAt, fixedNow);

    final reread = (await CalibrationStore.load()).read();
    expect(reread.records[CalibrationKey.unknown]!.offsetDb, 150);
  });

  group('guided measurement', () {
    test('collects samples until complete', () {
      final controller = memoryController();
      addTearDown(controller.dispose);
      expect(controller.isMeasuring, isFalse);
      expect(controller.sampleCount, 0);

      controller.beginMeasurement();
      expect(controller.isMeasuring, isTrue);
      for (var i = 0; i < measurementSamples - 1; i++) {
        controller.addSample(94);
      }
      expect(controller.measurementComplete, isFalse);
      controller.addSample(94);
      expect(controller.measurementComplete, isTrue);
      expect(controller.isMeasuring, isFalse);
      expect(controller.measuredLevel, 94);
    });

    test('samples before begin are ignored', () {
      final controller = memoryController();
      addTearDown(controller.dispose);
      controller.addSample(94);
      expect(controller.sampleCount, 0);
      expect(controller.measuredLevel, isNull);
    });

    test('cancel clears the in-progress measurement', () {
      final controller = memoryController();
      addTearDown(controller.dispose);
      controller
        ..beginMeasurement()
        ..addSample(94)
        ..cancelMeasurement();
      expect(controller.sampleCount, 0);
      expect(controller.measurementComplete, isFalse);
    });

    test('saveMeasurement writes the offset and resets', () async {
      final controller = memoryController();
      addTearDown(controller.dispose);
      controller.beginMeasurement();
      for (var i = 0; i < measurementSamples; i++) {
        controller.addSample(91.5);
      }
      await controller.saveMeasurement(
        referenceDb: 94,
        method: CalibrationMethod.acousticCalibrator,
      );

      final record = controller.state.activeRecord!;
      expect(record.offsetDb, closeTo(2.5, 1e-9));
      expect(record.method, CalibrationMethod.acousticCalibrator);
      expect(record.calibratedAt, fixedNow);
      expect(controller.sampleCount, 0);
      expect(controller.isMeasuring, isFalse);
    });

    test('saveMeasurement throws without a stable measurement', () async {
      final controller = memoryController();
      addTearDown(controller.dispose);
      await expectLater(
        controller.saveMeasurement(
          referenceDb: 94,
          method: CalibrationMethod.acousticCalibrator,
        ),
        throwsStateError,
      );

      controller.beginMeasurement();
      for (var i = 0; i < measurementSamples; i++) {
        controller.addSample(i.isEven ? 80.0 : 95.0);
      }
      expect(controller.measuredLevel, isNull);
      await expectLater(
        controller.saveMeasurement(
          referenceDb: 94,
          method: CalibrationMethod.acousticCalibrator,
        ),
        throwsStateError,
      );
    });
  });
}
