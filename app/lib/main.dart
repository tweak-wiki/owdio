import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/audio/audio_capture.dart';
import 'package:owdio/src/core/audio/audio_route_monitor.dart';
import 'package:owdio/src/core/audio/audio_session.dart';
import 'package:owdio/src/core/audio/background_service.dart';
import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/core/calibration/calibration_store.dart';
import 'package:owdio/src/core/dose/alert_notifier.dart';
import 'package:owdio/src/core/dose/dose_alerts_controller.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/core/sync/sync_client.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/calibration/calibration_view.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';

/// Entry point: audio routing, calibration, sessions, alerts, then the meter.
///
/// Every calibration change re-applies the active envelope's offset to
/// the meter pipeline. [audioSession], [database], [notifier], [capture],
/// [background], [orgs], and [syncClient] are injectable for tests.
Future<void> main({
  AudioSession audioSession = const AudioSession(),
  AppDatabase? database,
  AlertNotifier? notifier,
  AudioCapture? capture,
  BackgroundService? background,
  OrgStore? orgs,
  SyncClient? syncClient,
  IdentityService? identity,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final meter = MeterController();
  final calibration = CalibrationController(
    store: await CalibrationStore.load(),
  );
  await calibration.load();
  calibration.addListener(() {
    meter.setCalibrationOffset(calibration.state.activeOffset);
  });
  meter.setCalibrationOffset(calibration.state.activeOffset);
  // Idle until recording: the recorder starts/stops the monitor, capture,
  // and background service per session, so background audio runs only
  // while a session is active.
  final monitor = AudioRouteMonitor(session: audioSession);
  final navigatorKey = GlobalKey<NavigatorState>();
  final alerts = DoseAlertsController(
    notifier:
        notifier ??
        LocalAlertNotifier(
          onTap: (payload) {
            if (payload == calibratePayload) {
              navigatorKey.currentState?.push(
                CupertinoPageRoute<void>(
                  builder: (_) => CalibrationView(
                    controller: calibration,
                    meter: meter,
                  ),
                ),
              );
            }
          },
        ),
  );
  final repo = DriftSessionRepository(database ?? AppDatabase());
  final teams = orgs ?? await OrgStore.load();
  final links = identity ?? await IdentityService.load(orgs: teams);
  final sync = syncClient ?? HttpSyncClient().upload;
  final recorder = SessionRecorder(
    meter: meter,
    repo: repo,
    calibration: calibration,
    routes: monitor,
    alerts: alerts,
    capture: capture ?? RecordAudioCapture(),
    background: background ?? const MethodChannelBackgroundService(),
  );
  WidgetsBinding.instance.addObserver(_RecordingLifecycle(recorder));
  runApp(
    MyApp(
      controller: meter,
      calibration: calibration,
      monitor: monitor,
      recorder: recorder,
      repo: repo,
      calendar: DeviceCalendarService(),
      alerts: alerts,
      navigatorKey: navigatorKey,
      orgs: teams,
      syncClient: sync,
      identity: links,
    ),
  );
}

/// Freezes chart ticks while the app is backgrounded or dimmed; metering
/// and persistence continue untouched.
class _RecordingLifecycle extends WidgetsBindingObserver {
  /// Observes lifecycle for [recorder].
  _RecordingLifecycle(this.recorder);

  /// Recorder whose chart ticks freeze off-screen.
  final SessionRecorder recorder;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    recorder.appResumed = state == AppLifecycleState.resumed;
  }
}

/// Root widget of the application.
class MyApp extends StatelessWidget {
  /// Creates the root widget, showing [controller]'s levels.
  const MyApp({
    required this.controller,
    required this.calibration,
    required this.monitor,
    required this.recorder,
    required this.repo,
    required this.calendar,
    required this.alerts,
    required this.navigatorKey,
    required this.orgs,
    required this.syncClient,
    required this.identity,
    super.key,
  });

  /// Meter state owned for the lifetime of the app.
  final MeterController controller;

  /// Calibration state owned for the lifetime of the app.
  final CalibrationController calibration;

  /// Route monitor owned for the lifetime of the app.
  ///
  /// Held here so the route subscription stays rooted while the app runs.
  // ignore: unreachable_from_main, owned for rooting, never read.
  final AudioRouteMonitor monitor;

  /// Session recorder owned for the lifetime of the app.
  final SessionRecorder recorder;

  /// Session persistence owned for the lifetime of the app.
  final SessionRepository repo;

  /// Calendar access owned for the lifetime of the app.
  final CalendarService calendar;

  /// Dose alerts owned for the lifetime of the app.
  final DoseAlertsController alerts;

  /// Root navigator for notification-tap routes.
  final GlobalKey<NavigatorState> navigatorKey;

  /// Orgs and associations owned for the lifetime of the app.
  final OrgStore orgs;

  /// Upload transport owned for the lifetime of the app.
  final SyncClient syncClient;

  /// Account linking owned for the lifetime of the app.
  final IdentityService identity;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      navigatorKey: navigatorKey,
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
