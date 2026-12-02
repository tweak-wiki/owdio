import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';

import 'fixtures/synthetic_pcm.dart';
import 'src/features/sessions/fakes.dart';

/// Feeds one second of synthetic sine through [controller] in valid frames.
void feedSine(MeterController controller, LevelPipeline pipeline) {
  final pcm = sinePcm();
  final frameLength = pipeline.frameLength;
  final frames = pcm.length ~/ frameLength;
  for (var i = 0; i < frames; i++) {
    final frame = Float32List(frameLength);
    for (var j = 0; j < frameLength; j++) {
      frame[j] = pcm[i * frameLength + j];
    }
    controller.pushPcm(frame);
  }
}

Future<void> pumpMeter(
  WidgetTester tester,
  MeterController controller, {
  CalibrationController? calibration,
  SessionRecorder? recorder,
  FakeSessionRepository? repo,
}) async {
  final ownedCalibration = calibration ?? CalibrationController();
  if (calibration == null) {
    addTearDown(ownedCalibration.dispose);
  }
  final ownedRepo = repo ?? FakeSessionRepository();
  final ownedRecorder =
      recorder ?? SessionRecorder(meter: controller, repo: ownedRepo);
  if (recorder == null) {
    addTearDown(ownedRecorder.dispose);
  }
  await tester.pumpWidget(
    MyMeterHarness(
      controller: controller,
      calibration: ownedCalibration,
      recorder: ownedRecorder,
      repo: ownedRepo,
      calendar: FakeCalendarService(),
    ),
  );
  await tester.pump();
}

/// Minimal harness mirroring main.dart wiring without calling runApp.
class MyMeterHarness extends StatelessWidget {
  /// Creates the harness around [controller].
  const MyMeterHarness({
    required this.controller,
    required this.calibration,
    required this.recorder,
    required this.repo,
    required this.calendar,
    super.key,
  });

  /// Meter state under test.
  final MeterController controller;

  /// Calibration state under test.
  final CalibrationController calibration;

  /// Recording state under test.
  final SessionRecorder recorder;

  /// Session persistence under test.
  final FakeSessionRepository repo;

  /// Calendar access under test.
  final FakeCalendarService calendar;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      home: MeterView(
        controller: controller,
        calibration: calibration,
        recorder: recorder,
        repo: repo,
        calendar: calendar,
      ),
    );
  }
}

CalibrationController calibratedController({required bool expired}) {
  final controller = CalibrationController();
  addTearDown(controller.dispose);
  controller.state.save(
    CalibrationRecord(
      offsetDb: 2.5,
      method: CalibrationMethod.manual,
      calibratedAt: expired ? DateTime.utc(2020) : DateTime.now(),
    ),
  );
  return controller;
}

void main() {
  testWidgets('idle meter shows em dashes, badge, and disclaimer', (
    tester,
  ) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    await pumpMeter(tester, controller);

    expect(find.text('owdio'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('UNCALIBRATED'), findsOneWidget);
    expect(
      find.byIcon(CupertinoIcons.exclamationmark_triangle),
      findsOneWidget,
    );
    expect(
      find.text('Indicative sound levels. Not IEC 61672 compliant.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Instant level unavailable'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Rolling average level unavailable'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Maximum hold level unavailable'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Peak level unavailable'), findsOneWidget);
  });

  testWidgets('readings update when frames arrive', (tester) async {
    final pipeline = LevelPipeline();
    final controller = MeterController(pipeline: pipeline);
    addTearDown(controller.dispose);

    await pumpMeter(tester, controller);
    expect(find.text('—'), findsNWidgets(4));

    feedSine(controller, pipeline);
    await tester.pump();

    expect(find.text('—'), findsNothing);
    // All four rows show finite decibel values once frames arrive.
    expect(find.textContaining('dB'), findsNWidgets(4));
    final levels = controller.levels;
    expect(
      find.bySemanticsLabel(
        levelSemanticsLabel(
          name: 'Instant',
          value: levels.instantA,
          weighting: 'A-weighted',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        levelSemanticsLabel(
          name: 'Peak',
          value: levels.peakC,
          weighting: 'C-weighted',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('reset returns the meter to em dashes', (tester) async {
    final pipeline = LevelPipeline();
    final controller = MeterController(pipeline: pipeline);
    addTearDown(controller.dispose);

    await pumpMeter(tester, controller);
    feedSine(controller, pipeline);
    await tester.pump();
    expect(find.text('—'), findsNothing);

    controller.reset();
    await tester.pump();
    expect(find.text('—'), findsNWidgets(4));
  });

  testWidgets('badge tracks calibration state', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final calibration = calibratedController(expired: false);

    await pumpMeter(tester, controller, calibration: calibration);
    expect(find.text('CALIBRATED'), findsOneWidget);
    expect(
      find.byIcon(CupertinoIcons.checkmark_seal),
      findsOneWidget,
    );
  });

  testWidgets('badge prompts recalibration past 12 months', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final calibration = calibratedController(expired: true);

    await pumpMeter(tester, controller, calibration: calibration);
    expect(find.text('RECALIBRATE'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.clock), findsOneWidget);
  });

  testWidgets('Calibrate button opens the calibration screen', (
    tester,
  ) async {
    final controller = MeterController();
    addTearDown(controller.dispose);

    await pumpMeter(tester, controller);
    await tester.tap(find.text('Calibrate'));
    await tester.pumpAndSettle();

    expect(find.text('Calibration'), findsOneWidget);
    expect(find.text('Headset envelope'), findsOneWidget);
  });

  testWidgets('Sessions button opens the history', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);

    await pumpMeter(tester, controller);
    await tester.tap(find.text('Sessions'));
    await tester.pumpAndSettle();

    expect(find.text('Sessions'), findsWidgets);
    expect(find.textContaining('No sessions yet'), findsOneWidget);
  });

  testWidgets('start/stop recording from the meter', (tester) async {
    final pipeline = LevelPipeline();
    final controller = MeterController(pipeline: pipeline);
    addTearDown(controller.dispose);
    final repo = FakeSessionRepository();
    final recorder = SessionRecorder(meter: controller, repo: repo);
    addTearDown(recorder.dispose);

    await pumpMeter(tester, controller, recorder: recorder, repo: repo);
    await tester.tap(find.text('Start session'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Recording'), findsOneWidget);

    feedSine(controller, pipeline);
    await tester.pumpAndSettle();
    expect(recorder.elapsedSeconds, 1);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Recording'), findsNothing);
    expect(find.text('Start session'), findsOneWidget);
    expect((await repo.sessionBundle(1))!.samples, hasLength(1));
  });

  testWidgets('storage block message shows on the meter', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final recorder = SessionRecorder(
      meter: controller,
      repo: FakeSessionRepository(),
      storageBytes: () async => sessionStorageBlockBytes,
    );
    addTearDown(recorder.dispose);

    await pumpMeter(tester, controller, recorder: recorder);
    await tester.tap(find.text('Start session'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Storage is full'), findsOneWidget);
  });
}
