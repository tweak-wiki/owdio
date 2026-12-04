// Patrol flow: native mic + notification permission grants.
//
// Run on a real device (fresh install grant state):
//   patrol test --target patrol_test/mic_permission_test.dart
// One-time native setup first: see ../patrol/ios_setup.md (iOS;
// Android ships scaffolded).
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/main.dart' as app;
import 'package:owdio/src/testing/patrol_keys.dart';
import 'package:patrol/patrol.dart';

import 'permissions.dart';

void main() {
  patrolTest('mic grant starts a live session', ($) async {
    await app.main();
    await $.tester.pumpAndSettle();

    await $(PatrolKeys.startSession).tap();
    // Capture asks for the mic first; dose alerts ask for
    // notifications once input flows.
    await grantIfVisible($);
    await grantIfVisible($);

    await $(PatrolKeys.recordingLabel).waitUntilVisible();
    await $(PatrolKeys.stopSession).tap();
    expect($(PatrolKeys.startSession), findsOneWidget);
  });
}
