import 'package:flutter/cupertino.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';

/// Entry point: builds the app with a single long-lived [MeterController].
void main() {
  runApp(MyApp(controller: MeterController()));
}

/// Root widget of the application.
class MyApp extends StatelessWidget {
  /// Creates the root widget, showing [controller]'s levels.
  const MyApp({required this.controller, super.key});

  /// Meter state owned for the lifetime of the app.
  final MeterController controller;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      home: MeterView(controller: controller),
    );
  }
}
