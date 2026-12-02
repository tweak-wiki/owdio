import 'package:flutter/foundation.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dose/alert_notifier.dart';
import 'package:owdio/src/core/dose/dose.dart';

/// Notification tap payload requesting the calibration flow.
const String calibratePayload = 'calibrate';

/// Quiet seconds under Noise Cancellation before the attenuation note shows.
const int ncNoteSeconds = 600;

/// Accumulates dose from recorded seconds and fires exposure alerts.
///
/// Fed one sample per recorded second (frame-driven, no timers): 50% and
/// 100% NIOSH dose plus the first 140 dB(C) peak each fire one notification.
/// Alerts fire on uncalibrated data too, qualified and linked to calibration.
class DoseAlertsController extends ChangeNotifier {
  /// Creates alerts delivering through [notifier].
  DoseAlertsController({required this.notifier});

  /// Alert delivery.
  final AlertNotifier notifier;

  /// Incremental dose behind the alerts.
  final DoseTracker tracker = DoseTracker();

  /// Quiet sub-80 dB seconds under Noise Cancellation.
  int _quietNc = 0;

  bool _half = false;
  bool _full = false;
  bool _peak = false;

  /// Accumulated dose in percent of the daily allowance.
  double get dosePercent => tracker.dosePercent;

  /// HSE band of the Leq so far.
  HseBand get hseBand => tracker.hseBand;

  /// True once 100% dose has fired (over-exposure banner).
  bool get overExposed => _full;

  /// True after 10 quiet minutes under Noise Cancellation.
  bool get ncNoteVisible => _quietNc >= ncNoteSeconds;

  /// Requests notification permission; alerts queue regardless.
  Future<bool> ensurePermission() => notifier.ensurePermission();

  /// Folds one recorded second into the dose and fires crossing alerts.
  Future<void> addSample({
    required double instantA,
    required double peakC,
    required String ancMode,
    required bool calibrated,
  }) async {
    tracker.addSecond(instantA);
    if (instantA.isFinite &&
        instantA < doseThresholdDbA &&
        ancMode == AncMode.noiseCancellation.name) {
      _quietNc++;
    } else {
      _quietNc = 0;
    }
    final mode = AncMode.parse(ancMode);
    if (!_half && tracker.dosePercent >= doseWarnPercent) {
      _half = true;
      await _fire(
        id: 1,
        title: 'Half your daily noise dose',
        body:
            'Session reached 50% of the NIOSH daily allowance '
            '(${tracker.dosePercent.toStringAsFixed(0)}%)',
        mode: mode,
        calibrated: calibrated,
      );
    }
    if (!_full && tracker.dosePercent >= doseLimitPercent) {
      _full = true;
      await _fire(
        id: 2,
        title: 'Daily noise dose reached',
        body: 'Session reached 100% of the NIOSH daily allowance',
        mode: mode,
        calibrated: calibrated,
      );
    }
    if (!_peak && peakC.isFinite && peakC >= peakAlertDbC) {
      _peak = true;
      await _fire(
        id: 3,
        title: '140 dB(C) peak detected',
        body: 'Peak hit ${peakC.toStringAsFixed(1)} dB(C)',
        mode: mode,
        calibrated: calibrated,
      );
    }
    notifyListeners();
  }

  /// Clears dose and fired flags for a new session.
  void reset() {
    tracker.reset();
    _half = false;
    _full = false;
    _peak = false;
    _quietNc = 0;
    notifyListeners();
  }

  Future<void> _fire({
    required int id,
    required String title,
    required String body,
    required AncMode mode,
    required bool calibrated,
  }) {
    final qualification = calibrated ? '' : 'UNCALIBRATED — ';
    final context = switch (mode) {
      AncMode.noiseCancellation =>
        ' Mic reading is attenuated by Noise Cancellation; '
            'the room may be louder.',
      AncMode.unknown => '',
      _ => ' Headset: ${mode.label}.',
    };
    return notifier.notify(
      id: id,
      title: title,
      body: '$qualification$body.$context',
      payload: calibrated ? null : calibratePayload,
    );
  }
}
