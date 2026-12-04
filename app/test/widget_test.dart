import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dose/dose_alerts_controller.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/core/sync/sync_client.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures/synthetic_pcm.dart';
import 'src/core/dose/dose_alerts_controller_test.dart' show FakeAlertNotifier;
import 'src/core/identity/identity_client_test.dart' show FakeIdentityClient;
import 'src/core/identity/identity_service_test.dart' show FakeSignIn;
import 'src/core/sync/sync_client_test.dart' show FakeSyncClient;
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
  DoseAlertsController? alerts,
  SessionRecorder? recorder,
  FakeSessionRepository? repo,
}) async {
  final ownedCalibration = calibration ?? CalibrationController();
  if (calibration == null) {
    addTearDown(ownedCalibration.dispose);
  }
  final ownedAlerts =
      alerts ?? DoseAlertsController(notifier: FakeAlertNotifier());
  if (alerts == null) {
    addTearDown(ownedAlerts.dispose);
  }
  final ownedRepo = repo ?? FakeSessionRepository();
  SharedPreferences.setMockInitialValues({});
  final ownedOrgs = OrgStore(await SharedPreferences.getInstance());
  final ownedIdentity = IdentityService(
    prefs: await SharedPreferences.getInstance(),
    orgs: ownedOrgs,
    client: FakeIdentityClient(),
    providers: {
      googleProviderId: FakeSignIn(),
      appleProviderId: FakeSignIn(),
    },
  );
  final ownedRecorder =
      recorder ?? SessionRecorder(meter: controller, repo: ownedRepo);
  if (recorder == null) {
    addTearDown(ownedRecorder.dispose);
  }
  await tester.pumpWidget(
    MyMeterHarness(
      controller: controller,
      calibration: ownedCalibration,
      alerts: ownedAlerts,
      recorder: ownedRecorder,
      repo: ownedRepo,
      calendar: FakeCalendarService(),
      orgs: ownedOrgs,
      identity: ownedIdentity,
      syncClient: FakeSyncClient().upload,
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
    required this.alerts,
    required this.recorder,
    required this.repo,
    required this.calendar,
    required this.orgs,
    required this.identity,
    required this.syncClient,
    super.key,
  });

  /// Meter state under test.
  final MeterController controller;

  /// Calibration state under test.
  final CalibrationController calibration;

  /// Dose alerts under test.
  final DoseAlertsController alerts;

  /// Recording state under test.
  final SessionRecorder recorder;

  /// Session persistence under test.
  final FakeSessionRepository repo;

  /// Calendar access under test.
  final FakeCalendarService calendar;

  /// Orgs under test.
  final OrgStore orgs;

  /// Account linking under test.
  final IdentityService identity;

  /// Upload transport under test.
  final SyncClient syncClient;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      home: MeterView(
        controller: controller,
        calibration: calibration,
        alerts: alerts,
        recorder: recorder,
        repo: repo,
        calendar: calendar,
        orgs: orgs,
        identity: identity,
        syncClient: syncClient,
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

DoseAlertsController alertsController() {
  final alerts = DoseAlertsController(notifier: FakeAlertNotifier());
  addTearDown(alerts.dispose);
  return alerts;
}

Future<void> addDoseSeconds(
  DoseAlertsController alerts,
  int count, {
  double instantA = 100,
  bool calibrated = true,
}) async {
  for (var i = 0; i < count; i++) {
    await alerts.addSample(
      instantA: instantA,
      peakC: 90,
      ancMode: 'off',
      calibrated: calibrated,
    );
  }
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

  testWidgets('dose chip tracks live dose and HSE band', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final alerts = alertsController();

    await pumpMeter(tester, controller, alerts: alerts);
    expect(find.text('Dose 0% · HSE below 80'), findsOneWidget);

    await addDoseSeconds(alerts, 450);
    await tester.pump();
    expect(find.text('Dose 50% · HSE 85+'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Noise dose 50 percent. Above HSE upper action value (85 dBA)',
      ),
      findsOneWidget,
    );
  });

  testWidgets('uncalibrated over-exposure links calibration', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final alerts = alertsController();

    await pumpMeter(tester, controller, alerts: alerts);
    await addDoseSeconds(alerts, 900, calibrated: false);
    await tester.pump();

    expect(
      find.text('UNCALIBRATED — daily noise dose reached'),
      findsOneWidget,
    );
    await tester.tap(find.text('Calibrate').last);
    await tester.pumpAndSettle();
    expect(find.text('Headset envelope'), findsOneWidget);
  });

  testWidgets('calibrated over-exposure has no calibration link', (
    tester,
  ) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final alerts = alertsController();

    await pumpMeter(
      tester,
      controller,
      calibration: calibratedController(expired: false),
      alerts: alerts,
    );
    await addDoseSeconds(alerts, 900);
    await tester.pump();

    expect(find.text('Daily noise dose reached'), findsOneWidget);
    // Only the navigation-bar Calibrate button exists.
    expect(find.text('Calibrate'), findsOneWidget);
  });

  testWidgets('attenuation note shows after quiet NC minutes', (tester) async {
    final controller = MeterController();
    addTearDown(controller.dispose);
    final alerts = alertsController();

    await pumpMeter(tester, controller, alerts: alerts);
    expect(find.textContaining('may be louder'), findsNothing);

    for (var i = 0; i < 600; i++) {
      await alerts.addSample(
        instantA: 70,
        peakC: 80,
        ancMode: 'noiseCancellation',
        calibrated: true,
      );
    }
    await tester.pump();
    expect(find.textContaining('may be louder'), findsOneWidget);
  });
}
