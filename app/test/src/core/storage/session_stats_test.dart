import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dose/dose.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';

SessionBundle bundleOf({
  List<LevelSample> samples = const [],
  List<SessionMarker> markers = const [],
  DateTime? endedAt,
}) => SessionBundle(
  session: Session(
    id: 3,
    startedAt: DateTime.utc(2026, 11, 30, 20),
    endedAt: endedAt,
    scaleVersion: sessionScaleVersion,
  ),
  samples: samples,
  markers: markers,
);

LevelSample sample({
  int offset = 0,
  double instantA = 80,
  double peakC = 90,
  bool calibrated = true,
  String device = 'BluetoothHFP',
  String ancMode = 'noiseCancellation',
}) => LevelSample(
  id: offset,
  sessionId: 3,
  offsetSeconds: offset,
  instantA: instantA,
  leq: 79,
  peakC: peakC,
  device: device,
  ancMode: ancMode,
  calibrated: calibrated,
  offsetDb: 0,
);

void main() {
  test('empty session summarizes to silence', () {
    final stats = summarizeSession(
      bundleOf(endedAt: DateTime.utc(2026, 11, 30, 20, 0, 10)),
    );
    expect(stats.duration, const Duration(seconds: 10));
    expect(stats.overallLeq, double.negativeInfinity);
    expect(stats.sessionPeak, double.negativeInfinity);
    expect(stats.sampleCount, 0);
    expect(stats.uncalibratedSeconds, 0);
    expect(stats.envelopes, isEmpty);
  });

  test('open session spans its samples', () {
    final stats = summarizeSession(
      bundleOf(samples: [sample(), sample(offset: 1)]),
    );
    expect(stats.duration, const Duration(seconds: 2));
  });

  test('overall Leq is the energy mean', () {
    // 80 dB + 80 dB averages back to 80 dB.
    final stats = summarizeSession(
      bundleOf(
        samples: [sample(instantA: 80), sample(offset: 1, instantA: 80)],
      ),
    );
    expect(stats.overallLeq, closeTo(80, 1e-9));
    expect(stats.sessionPeak, 90);
  });

  test('non-finite samples are skipped, not fatal', () {
    final stats = summarizeSession(
      bundleOf(
        samples: [
          sample(instantA: double.negativeInfinity, peakC: double.nan),
          sample(offset: 1, instantA: 80, peakC: 84),
        ],
      ),
    );
    expect(stats.overallLeq, closeTo(80, 1e-9));
    expect(stats.sessionPeak, 84);
  });

  test('uncalibrated seconds and envelopes are counted', () {
    final stats = summarizeSession(
      bundleOf(
        samples: [
          sample(calibrated: false),
          sample(
            offset: 1,
            device: 'BuiltInMic',
            ancMode: 'unknown',
          ),
        ],
      ),
    );
    expect(stats.uncalibratedSeconds, 1);
    expect(
      stats.envelopes,
      {'BluetoothHFP / noiseCancellation', 'BuiltInMic / unknown'},
    );
  });

  test('dose and HSE band derive from instants', () {
    final stats = summarizeSession(
      bundleOf(
        samples: [
          for (var i = 0; i < 900; i++) sample(offset: i, instantA: 100),
        ],
      ),
    );
    expect(stats.dosePercent, closeTo(100, 1));
    expect(stats.hseBand, HseBand.aboveUpper);

    final mid = summarizeSession(bundleOf(samples: [sample(instantA: 82)]));
    expect(mid.dosePercent, closeTo(50 / 28800, 1e-12));
    expect(mid.hseBand, HseBand.between);
  });
}
