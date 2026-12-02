import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/calibration/calibration_store.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';

/// Entry point: loads calibration, then runs the meter screen.
///
/// Every calibration change re-applies the active envelope's offset to
/// the meter pipeline.
Future<void> main() async {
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
  runApp(MyApp(controller: meter, calibration: calibration));
}

/// Root widget of the application.
class MyApp extends StatelessWidget {
  /// Creates the root widget, showing [controller]'s levels.
  const MyApp({
    required this.controller,
    required this.calibration,
    super.key,
  });

  /// Meter state owned for the lifetime of the app.
  final MeterController controller;

  /// Calibration state owned for the lifetime of the app.
  final CalibrationController calibration;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      home: MeterView(controller: controller, calibration: calibration),
    );
  }
}
