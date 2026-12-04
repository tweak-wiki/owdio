import 'package:flutter/foundation.dart';

/// Widget keys shared by the app and `patrol_test/` flows.
abstract final class PatrolKeys {
  /// Live recording indicator (`● Recording Ns`).
  static const recordingLabel = ValueKey('patrol.recordingLabel');

  /// Start-session button on the meter screen.
  static const startSession = ValueKey('patrol.startSession');

  /// Stop-session button on the meter screen.
  static const stopSession = ValueKey('patrol.stopSession');
}
