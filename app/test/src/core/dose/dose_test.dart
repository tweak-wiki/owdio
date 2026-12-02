import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dose/dose.dart';

void main() {
  group('dosePercentOf', () {
    test('85 dBA for 8 h is 100%', () {
      expect(dosePercentOf(List.filled(8 * 3600, 85)), closeTo(100, 1e-6));
    });

    test('3 dB exchange halves the allowed time', () {
      expect(dosePercentOf(List.filled(4 * 3600, 88)), closeTo(100, 1e-6));
      expect(dosePercentOf(List.filled(8 * 3600, 82)), closeTo(50, 1e-6));
    });

    test('levels under 80 dBA contribute nothing', () {
      expect(dosePercentOf(List.filled(8 * 3600, 79.9)), 0);
      expect(dosePercentOf(const []), 0);
    });

    test('non-finite samples are skipped', () {
      expect(
        dosePercentOf([85, double.nan, double.negativeInfinity]),
        closeTo(100 / 28800, 1e-12),
      );
    });
  });

  group('HseBand', () {
    test('bands follow the 80/85 action values', () {
      expect(HseBand.of(79.9), HseBand.belowLower);
      expect(HseBand.of(80), HseBand.between);
      expect(HseBand.of(84.9), HseBand.between);
      expect(HseBand.of(85), HseBand.aboveUpper);
      expect(HseBand.of(double.negativeInfinity), HseBand.belowLower);
    });

    test('every band has labels', () {
      for (final band in HseBand.values) {
        expect(band.label, isNotEmpty);
        expect(band.description, isNotEmpty);
      }
    });
  });

  group('DoseTracker', () {
    test('accumulates dose and Leq incrementally', () {
      final tracker = DoseTracker();
      expect(tracker.dosePercent, 0);
      expect(tracker.leqA, double.negativeInfinity);
      expect(tracker.hseBand, HseBand.belowLower);

      tracker
        ..addSecond(85)
        ..addSecond(85);
      expect(tracker.dosePercent, closeTo(2 * 100 / 28800, 1e-12));
      expect(tracker.leqA, closeTo(85, 1e-9));
      expect(tracker.hseBand, HseBand.aboveUpper);
    });

    test('matches the batch function', () {
      final levels = [80.0, 85.0, 90.0, double.nan, 70.0];
      final tracker = DoseTracker();
      levels.forEach(tracker.addSecond);
      expect(tracker.dosePercent, dosePercentOf(levels));
    });

    test('reset clears for a new session', () {
      final tracker = DoseTracker()
        ..addSecond(100)
        ..reset();
      expect(tracker.dosePercent, 0);
      expect(tracker.leqA, double.negativeInfinity);
    });
  });
}
