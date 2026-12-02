import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('main launches the meter screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    unawaited(app.main());
    await tester.pumpAndSettle();

    expect(find.text('owdio'), findsOneWidget);
    expect(find.text('UNCALIBRATED'), findsOneWidget);
    expect(
      find.text('Indicative sound levels. Not IEC 61672 compliant.'),
      findsOneWidget,
    );
    // Fresh pipeline: silence renders as em dashes until frames arrive.
    expect(find.text('—'), findsNWidgets(4));
  });

  testWidgets('persisted offset applies to the meter at launch', (
    tester,
  ) async {
    const key = {'model': '', 'mode': 'unknown'};
    SharedPreferences.setMockInitialValues({
      'calibration.records.v1': jsonEncode({
        jsonEncode(key): {
          'offsetDb': 10.0,
          'method': 'manual',
          'calibratedAt': DateTime.now().toUtc().toIso8601String(),
        },
      }),
      'calibration.active.v1': jsonEncode(key),
    });
    unawaited(app.main());
    await tester.pumpAndSettle();

    expect(find.text('CALIBRATED'), findsOneWidget);
  });
}
