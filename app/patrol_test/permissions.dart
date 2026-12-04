import 'package:patrol/patrol.dart';

/// Grants the visible native permission dialog, if one appears.
Future<void> grantIfVisible(PatrolIntegrationTester $) async {
  if (await $.native.isPermissionDialogVisible(
    timeout: const Duration(seconds: 5),
  )) {
    await $.native.grantPermissionWhenInUse();
  }
}
