import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/sessions/recording_panel.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';

import 'fakes.dart';

Future<void> pumpPanel(
  WidgetTester tester,
  SessionRecorder recorder,
) => tester.pumpWidget(CupertinoApp(home: RecordingPanel(recorder: recorder)));

void main() {
  testWidgets('shows the write error until cleared', (tester) async {
    final meter = MeterController();
    addTearDown(meter.dispose);
    final recorder = SessionRecorder(
      meter: meter,
      repo: FakeSessionRepository(),
    );
    addTearDown(recorder.dispose);
    recorder.writeError = 'Exception: disk full';

    await pumpPanel(tester, recorder);
    expect(find.text('Exception: disk full'), findsOneWidget);

    recorder.writeError = null;
    recorder.notifyListeners();
    await tester.pump();
    expect(find.text('Exception: disk full'), findsNothing);
  });
}
