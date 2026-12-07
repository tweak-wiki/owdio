import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/calibration/calibration_view.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';

import '../../../fixtures/synthetic_pcm.dart';

final _fixedNow = DateTime.utc(2026, 11, 30, 12);

/// Feeds [count] frames of [pcm] starting at [first] through [meter].
void feedFrames(
  MeterController meter,
  List<double> pcm, {
  int first = 0,
  int count = 20,
  int frameLength = 4800,
}) {
  for (var f = 0; f < count; f++) {
    final frame = Float32List(frameLength);
    for (var j = 0; j < frameLength; j++) {
      frame[j] = pcm[(first + f) * frameLength + j];
    }
    meter.pushPcm(frame);
  }
}

Future<void> pumpCalibration(
  WidgetTester tester, {
  required CalibrationController calibration,
  required MeterController meter,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: CalibrationView(controller: calibration, meter: meter),
    ),
  );
  await tester.pump();
}

/// Taps [finder], scrolling it into view first.
///
/// Both settles matter: the scroll animation must finish before the tap
/// offset is computed, and async saves must rebuild before assertions.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Drags the manual slider's thumb by [dx]; value 0 sits left of center
/// now, so dragging from the track center would miss the thumb.
Future<void> dragThumb(
  WidgetTester tester,
  Finder slider,
  double dx,
) async {
  await tester.ensureVisible(slider);
  await tester.pumpAndSettle();
  final rect = tester.getRect(slider);
  const fraction =
      (0 - minCalibrationOffsetDb) /
      (maxCalibrationOffsetDb - minCalibrationOffsetDb);
  final thumb = Offset(
    rect.left + fraction * rect.width,
    rect.center.dy,
  );
  await tester.dragFrom(thumb, Offset(dx, 0));
  await tester.pump();
}

void main() {
  testWidgets('fresh screen shows envelope picker and UNCALIBRATED', (
    tester,
  ) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    expect(find.text('UNCALIBRATED'), findsOneWidget);
    expect(find.text('Headset envelope'), findsOneWidget);
    expect(find.text('Noise cancelling'), findsOneWidget);
    expect(find.text('Use envelope'), findsOneWidget);
  });

  testWidgets('envelope selection switches the active key', (tester) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    await tester.enterText(
      find.byType(CupertinoTextField).first,
      'AirPods Pro 3',
    );
    await tapVisible(tester, find.text('Noise cancelling'));
    await tapVisible(tester, find.text('Use envelope'));

    expect(
      calibration.state.active,
      const CalibrationKey(
        model: 'AirPods Pro 3',
        mode: AncMode.noiseCancellation,
      ),
    );
  });

  testWidgets('manual flow saves the slider offset', (tester) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    expect(find.text('Offset +0.0 dB'), findsOneWidget);
    final slider = find.byType(CupertinoSlider);
    await dragThumb(tester, slider, 800);
    expect(find.text('Offset +150.0 dB'), findsOneWidget);
    await tapVisible(tester, find.text('Save'));

    final record = calibration.state.activeRecord!;
    expect(record.offsetDb, 150);
    expect(record.method, CalibrationMethod.manual);
    expect(record.calibratedAt, _fixedNow);
    expect(
      // Badge may have scrolled out of view; state, not position, matters.
      find.text(
        'CALIBRATED +150.0 dB · Manual 2026-11-30',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });

  testWidgets('manual flow supports negative offsets', (tester) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    final slider = find.byType(CupertinoSlider);
    await dragThumb(tester, slider, -800);
    expect(find.text('Offset −20.0 dB'), findsOneWidget);
  });

  testWidgets('calibrator flow measures and saves end to end', (
    tester,
  ) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    await tapVisible(tester, find.text('Calibrator'));
    final pcm = sinePcm(seconds: 6);
    // Pre-roll: settle the meter's exponential averager before sampling.
    feedFrames(meter, pcm, count: 15);
    await tester.pump();
    await tapVisible(tester, find.text('Start measurement'));
    expect(find.text('Measuring 0 / 20…'), findsOneWidget);
    feedFrames(meter, pcm, first: 15);
    await tester.pump();

    expect(find.textContaining('Stable at'), findsOneWidget);
    final measured = calibration.measuredLevel!;
    // −20 dBFS tone: the full sensitivity offset must survive the clamp.
    expect(measured, closeTo(-20, 1));
    await tapVisible(tester, find.text('Save offset'));

    final record = calibration.state.activeRecord!;
    expect(record.offsetDb, closeTo(94 - measured, 1e-9));
    // The sensitivity offset is large positive — that is the #76 fix.
    expect(record.offsetDb, greaterThan(100));
    expect(record.method, CalibrationMethod.acousticCalibrator);
    expect(
      find.text(
        'CALIBRATED ${formatSignedDb(record.offsetDb)} · '
        'Acoustic calibrator 2026-11-30',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });

  testWidgets('unstable measurement must be retried, not saved', (
    tester,
  ) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    await tapVisible(tester, find.text('Calibrator'));
    await tapVisible(tester, find.text('Start measurement'));
    final loud = sinePcm(dbfs: -10, seconds: 3);
    final quiet = sinePcm(dbfs: -40, seconds: 3);
    for (var f = 0; f < measurementSamples; f++) {
      feedFrames(meter, f.isEven ? loud : quiet, first: f, count: 1);
    }
    await tester.pump();

    expect(
      find.text('Unstable — check the setup and measure again'),
      findsOneWidget,
    );
    expect(find.text('Save offset'), findsNothing);
    expect(calibration.state.isActiveCalibrated, isFalse);
  });

  testWidgets('reference flow saves against the entered reading', (
    tester,
  ) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    await tapVisible(tester, find.text('Reference'));
    final referenceField = find
        .byType(CupertinoTextField, skipOffstage: false)
        .at(1);
    await tester.ensureVisible(referenceField);
    await tester.enterText(referenceField, 'not a number');
    await tester.pump();
    // Pre-roll: settle the meter's exponential averager before sampling.
    final pcm = sinePcm(seconds: 6);
    feedFrames(meter, pcm, count: 15);
    await tester.pump();
    await tapVisible(tester, find.text('Start measurement'));
    feedFrames(meter, pcm, first: 15);
    await tester.pump();
    expect(find.textContaining('Stable at'), findsOneWidget);
    final measured = calibration.measuredLevel!;
    final save = tester.widget<CupertinoButton>(
      find.widgetWithText(CupertinoButton, 'Save offset'),
    );
    expect(save.enabled, isFalse);

    await tester.ensureVisible(referenceField);
    await tester.pumpAndSettle();
    await tester.enterText(referenceField, '90');
    await tester.pump();
    await tapVisible(tester, find.text('Save offset'));
    final record = calibration.state.activeRecord!;
    expect(record.offsetDb, closeTo(90 - measured, 1e-9)); // 90 − (−20).
    expect(record.method, CalibrationMethod.referenceMeter);
  });

  testWidgets('114 dB calibrator level is selectable', (tester) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    await tapVisible(tester, find.text('Calibrator'));
    await tapVisible(tester, find.text('114 dB'));
    final pcm = sinePcm(seconds: 6);
    feedFrames(meter, pcm, count: 15);
    await tester.pump();
    await tapVisible(tester, find.text('Start measurement'));
    feedFrames(meter, pcm, first: 15);
    await tester.pump();
    expect(find.textContaining('Stable at'), findsOneWidget);
    final measured = calibration.measuredLevel!;
    await tapVisible(tester, find.text('Save offset'));
    expect(
      calibration.state.activeRecord!.offsetDb,
      closeTo(114 - measured, 1e-9),
    );
  });

  testWidgets('expired record shows the recalibration reminder', (
    tester,
  ) async {
    final calibration = CalibrationController(
      state: CalibrationState(
        records: {
          CalibrationKey.unknown: CalibrationRecord(
            offsetDb: 1.5,
            method: CalibrationMethod.acousticCalibrator,
            calibratedAt: DateTime.utc(2020),
          ),
        },
      ),
      clock: () => _fixedNow,
    );
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    expect(
      find.text(
        'RECALIBRATE · Acoustic calibrator 2020-01-01 is over 12 months old',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancel stops a measurement', (tester) async {
    final calibration = CalibrationController(clock: () => _fixedNow);
    final meter = MeterController();
    addTearDown(calibration.dispose);
    addTearDown(meter.dispose);
    await pumpCalibration(
      tester,
      calibration: calibration,
      meter: meter,
    );

    await tapVisible(tester, find.text('Calibrator'));
    await tapVisible(tester, find.text('Start measurement'));
    final pcm = sinePcm(seconds: 1);
    feedFrames(meter, pcm, count: 5);
    await tester.pump();
    expect(find.text('Measuring 5 / 20…'), findsOneWidget);
    await tapVisible(tester, find.text('Cancel'));
    expect(find.text('Start measurement'), findsOneWidget);
    expect(calibration.sampleCount, 0);
  });
}
