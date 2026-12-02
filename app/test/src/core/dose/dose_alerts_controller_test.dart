import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dose/alert_notifier.dart';
import 'package:owdio/src/core/dose/dose.dart';
import 'package:owdio/src/core/dose/dose_alerts_controller.dart';

/// Captured notification.
class FiredAlert {
  /// Creates a capture of [id], [title], [body], and [payload].
  const FiredAlert(this.id, this.title, this.body, this.payload);

  /// Notification id.
  final int id;

  /// Notification title.
  final String title;

  /// Notification body.
  final String body;

  /// Tap payload.
  final String? payload;
}

/// Scriptable [AlertNotifier] shared with meter widget tests.
class FakeAlertNotifier implements AlertNotifier {
  /// Fired alerts, oldest first.
  final List<FiredAlert> fired = [];

  /// Permission grants.
  int permissionRequests = 0;

  @override
  Future<bool> ensurePermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> notify({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    fired.add(FiredAlert(id, title, body, payload));
  }
}

void main() {
  late FakeAlertNotifier notifier;
  late DoseAlertsController alerts;

  setUp(() {
    notifier = FakeAlertNotifier();
    alerts = DoseAlertsController(notifier: notifier);
    addTearDown(alerts.dispose);
  });

  Future<void> addSeconds(
    int count, {
    double instantA = 70,
    double peakC = 90,
    String ancMode = 'off',
    bool calibrated = true,
  }) async {
    for (var i = 0; i < count; i++) {
      await alerts.addSample(
        instantA: instantA,
        peakC: peakC,
        ancMode: ancMode,
        calibrated: calibrated,
      );
    }
  }

  test('fresh controller has no dose, band, or flags', () {
    expect(alerts.dosePercent, 0);
    expect(alerts.hseBand, HseBand.belowLower);
    expect(alerts.overExposed, isFalse);
    expect(alerts.ncNoteVisible, isFalse);
  });

  test('50% and 100% fire once each from a scripted sequence', () async {
    // 100 dBA accrues ~0.111% per second: 450 s → 50%, 900 s → 100%.
    await addSeconds(450, instantA: 100);
    expect(alerts.dosePercent, closeTo(50, 1));
    expect(notifier.fired.map((a) => a.id), [1]);
    expect(notifier.fired.single.title, contains('Half'));
    expect(alerts.overExposed, isFalse);

    await addSeconds(450, instantA: 100);
    expect(alerts.dosePercent, closeTo(100, 1));
    expect(notifier.fired.map((a) => a.id), [1, 2]);
    expect(notifier.fired.last.title, contains('reached'));
    expect(alerts.overExposed, isTrue);

    // No repeats past the crossings.
    await addSeconds(100, instantA: 100);
    expect(notifier.fired, hasLength(2));
  });

  test('140 dB(C) peak fires once', () async {
    await addSeconds(5, peakC: 139.9);
    expect(notifier.fired, isEmpty);

    await alerts.addSample(
      instantA: 90,
      peakC: 140,
      ancMode: 'off',
      calibrated: true,
    );
    expect(notifier.fired.map((a) => a.id), [3]);
    expect(notifier.fired.single.body, contains('140.0 dB(C)'));

    await alerts.addSample(
      instantA: 90,
      peakC: 145,
      ancMode: 'off',
      calibrated: true,
    );
    expect(notifier.fired, hasLength(1));
  });

  test('uncalibrated alerts qualify and link calibration', () async {
    await addSeconds(900, instantA: 100, calibrated: false);
    expect(notifier.fired.map((a) => a.id), [1, 2]);
    for (final alert in notifier.fired) {
      expect(alert.body, startsWith('UNCALIBRATED'));
      expect(alert.payload, calibratePayload);
    }
  });

  test('calibrated alerts carry no payload', () async {
    await addSeconds(900, instantA: 100);
    for (final alert in notifier.fired) {
      expect(alert.payload, isNull);
    }
  });

  test('noise-cancelling alerts warn about attenuation', () async {
    await addSeconds(
      900,
      instantA: 100,
      ancMode: AncMode.noiseCancellation.name,
    );
    expect(notifier.fired, hasLength(2));
    expect(notifier.fired.last.body, contains('attenuated'));
  });

  test('other modes tag the headset', () async {
    await addSeconds(900, instantA: 100, ancMode: AncMode.off.name);
    expect(notifier.fired.last.body, contains('Headset: Off'));
  });

  test('ten quiet NC minutes raise the attenuation note', () async {
    await addSeconds(
      ncNoteSeconds,
      instantA: 70,
      ancMode: AncMode.noiseCancellation.name,
    );
    expect(alerts.ncNoteVisible, isTrue);

    // A loud second clears it.
    await alerts.addSample(
      instantA: 80,
      peakC: 90,
      ancMode: AncMode.noiseCancellation.name,
      calibrated: true,
    );
    expect(alerts.ncNoteVisible, isFalse);
  });

  test('note needs both quiet and NC together', () async {
    await addSeconds(ncNoteSeconds, ancMode: 'off');
    expect(alerts.ncNoteVisible, isFalse);

    await addSeconds(
      ncNoteSeconds,
      instantA: 85,
      ancMode: AncMode.noiseCancellation.name,
    );
    expect(alerts.ncNoteVisible, isFalse);
  });

  test('reset clears dose and fired flags', () async {
    await addSeconds(900, instantA: 100);
    expect(notifier.fired, hasLength(2));
    alerts.reset();

    expect(alerts.dosePercent, 0);
    expect(alerts.overExposed, isFalse);
    await addSeconds(450, instantA: 100);
    expect(notifier.fired, hasLength(3));
  });

  test('ensurePermission passes through', () async {
    expect(await alerts.ensurePermission(), isTrue);
    expect(notifier.permissionRequests, 1);
  });
}
