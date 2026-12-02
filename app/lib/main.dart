import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:owdio/src/core/audio/audio_route_monitor.dart';
import 'package:owdio/src/core/audio/audio_session.dart';
import 'package:owdio/src/core/calibration/calibration_store.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';

/// Entry point: starts audio routing, loads calibration, runs the meter.
///
/// Every calibration change re-applies the active envelope's offset to
/// the meter pipeline. [audioSession] is injectable for tests.
Future<void> main({AudioSession audioSession = const AudioSession()}) async {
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
  final monitor = AudioRouteMonitor(session: audioSession);
  try {
    await monitor.start();
  } on MissingPluginException catch (_) {
    // Android has no audio_session channel; routing lives on audio_route.
  }
  runApp(MyApp(controller: meter, calibration: calibration, monitor: monitor));
}

/// Root widget of the application.
class MyApp extends StatelessWidget {
  /// Creates the root widget, showing [controller]'s levels.
  const MyApp({
    required this.controller,
    required this.calibration,
    required this.monitor,
    super.key,
  });

  /// Meter state owned for the lifetime of the app.
  final MeterController controller;

  /// Calibration state owned for the lifetime of the app.
  final CalibrationController calibration;

  /// Route monitor owned for the lifetime of the app.
  ///
  /// Held here so the route subscription stays rooted while the app runs.
  final AudioRouteMonitor monitor;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      home: MeterView(controller: controller, calibration: calibration),
    );
  }
}
