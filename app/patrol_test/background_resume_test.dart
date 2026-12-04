// Patrol flow: a session survives home + reopen with metering intact.
//
// Run on a real device:
//   patrol test --target patrol_test/background_resume_test.dart
// One-time native setup first: see ../patrol/ios_setup.md (iOS;
// Android ships scaffolded).
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/main.dart' as app;
import 'package:owdio/src/testing/patrol_keys.dart';
import 'package:patrol/patrol.dart';

import 'permissions.dart';

void main() {
  patrolTest('session survives backgrounding', ($) async {
    await app.main();
    await $.tester.pumpAndSettle();

    await $(PatrolKeys.startSession).tap();
    await grantIfVisible($);
    await grantIfVisible($);
    await $(PatrolKeys.recordingLabel).waitUntilVisible();

    await $.native.pressHome();
    await Future<void>.delayed(const Duration(seconds: 3));
    await $.native.openApp();
    await $.tester.pumpAndSettle();

    await $(PatrolKeys.recordingLabel).waitUntilVisible();
    await $(PatrolKeys.stopSession).tap();
    expect($(PatrolKeys.startSession), findsOneWidget);
  });
}
