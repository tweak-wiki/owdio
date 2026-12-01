import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';

import 'fixtures/synthetic_pcm.dart';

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

Future<void> pumpMeter(WidgetTester tester, MeterController controller) async {
  await tester.pumpWidget(MyMeterHarness(controller: controller));
  await tester.pump();
}

/// Minimal harness mirroring main.dart wiring without calling runApp.
class MyMeterHarness extends StatelessWidget {
  /// Creates the harness around [controller].
  const MyMeterHarness({required this.controller, super.key});

  /// Meter state under test.
  final MeterController controller;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(home: MeterView(controller: controller));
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
}
