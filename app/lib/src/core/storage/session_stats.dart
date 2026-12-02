import 'dart:math';

import 'package:owdio/src/core/storage/session_repository.dart';

/// Derived numbers for one session, computed from its samples.
class SessionStats {
  /// Creates stats; see [summarizeSession].
  const SessionStats({
    required this.duration,
    required this.overallLeq,
    required this.sessionPeak,
    required this.sampleCount,
    required this.uncalibratedSeconds,
    required this.envelopes,
  });

  /// Wall-clock length (open sessions span their samples).
  final Duration duration;

  /// Energy mean of the per-second instants; −∞ when no finite sample.
  final double overallLeq;

  /// Highest held peak; −∞ when no finite sample.
  final double sessionPeak;

  /// Recorded seconds.
  final int sampleCount;

  /// Seconds recorded without a calibration offset.
  final int uncalibratedSeconds;

  /// Distinct `device / ancMode` envelopes observed.
  final Set<String> envelopes;
}

/// Summarizes [bundle]'s samples into display/export numbers.
SessionStats summarizeSession(SessionBundle bundle) {
  final samples = bundle.samples;
  final session = bundle.session;
  final duration =
      session.endedAt?.difference(session.startedAt) ??
      Duration(seconds: samples.length);
  var energy = 0.0;
  var finite = 0;
  var peak = double.negativeInfinity;
  var uncalibrated = 0;
  final envelopes = <String>{};
  for (final sample in samples) {
    if (sample.instantA.isFinite) {
      energy += pow(10, sample.instantA / 10);
      finite++;
    }
    if (sample.peakC.isFinite && sample.peakC > peak) {
      peak = sample.peakC;
    }
    if (!sample.calibrated) {
      uncalibrated++;
    }
    envelopes.add('${sample.device} / ${sample.ancMode}');
  }
  return SessionStats(
    duration: duration,
    overallLeq: finite == 0
        ? double.negativeInfinity
        : 10 * log(energy / finite) / ln10,
    sessionPeak: peak,
    sampleCount: samples.length,
    uncalibratedSeconds: uncalibrated,
    envelopes: envelopes,
  );
}
