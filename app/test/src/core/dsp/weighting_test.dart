import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dsp/weighting.dart';

import '../../../fixtures/synthetic_pcm.dart';

// IEC 61672-1 closed-form A-weighting (dB, relative, 0 dB at 1 kHz).
double closedFormA(double f) {
  double ra(double freq) {
    const f1 = 20.6;
    const f2 = 107.7;
    const f3 = 737.9;
    const f4 = 12194.0;
    final fSq = freq * freq;
    final num = f4 * f4 * fSq * fSq;
    final den =
        (fSq + f1 * f1) *
        sqrt((fSq + f2 * f2) * (fSq + f3 * f3)) *
        (fSq + f4 * f4);
    return num / den;
  }

  return 20 * log(ra(f) / ra(1000)) / ln10;
}

// Steady-state gain (dB) of [filter] at [freqHz] measured with a sine.
double measuredGain(
  WeightingFilter filter,
  double freqHz, {
  int sampleRate = 48000,
  double dbfs = -20,
}) {
  final pcm = sinePcm(
    freqHz: freqHz,
    dbfs: dbfs,
    seconds: 2,
    sampleRate: sampleRate,
  );
  final ref = rmsDbfs(pcm);
  final n = pcm.length;
  final buf = Float32List.fromList(pcm);
  filter
    ..reset()
    ..processInPlace(buf);
  var sum = 0.0;
  // Measure over the second half (steady state).
  for (var i = n ~/ 2; i < n; i++) {
    sum += buf[i] * buf[i];
  }
  final out = 20 * log(sqrt(sum / (n - n ~/ 2))) / ln10;
  return out - ref;
}

void main() {
  group('A-weighting', () {
    test('matches IEC 61672 closed form within 1.5 dB, 125-8000 Hz', () {
      final a = AFilter(48000);
      for (final f in [125.0, 250.0, 500.0, 1000.0, 2000.0, 4000.0, 8000.0]) {
        expect(
          measuredGain(a, f),
          closeTo(closedFormA(f), 1.5),
          reason: 'A($f Hz)',
        );
      }
    });

    test('rolls off monotonically below 1 kHz', () {
      final a = AFilter(48000);
      final gains = [
        125.0,
        250.0,
        500.0,
        1000.0,
      ].map((f) => measuredGain(a, f)).toList();
      for (var i = 0; i + 1 < gains.length; i++) {
        expect(gains[i + 1], greaterThan(gains[i]));
      }
    });

    test('0 dB at 1 kHz at a second sample rate', () {
      final a = AFilter(16000);
      expect(measuredGain(a, 1000, sampleRate: 16000), closeTo(0, 0.5));
    });

    test('reset clears state', () {
      final a = AFilter(48000);
      final loud = Float32List.fromList(List.filled(4800, 1));
      a
        ..processInPlace(loud)
        ..reset();
      final quiet = Float32List(4800);
      a.processInPlace(quiet);
      for (final v in quiet) {
        expect(v, 0);
      }
    });
  });

  group('C-weighting', () {
    test('0 dB peak at 1 kHz', () {
      final c = CFilter(48000);
      final pcm = sinePcm(seconds: 2);
      final buf = Float32List.fromList(pcm);
      c
        ..reset()
        ..processInPlace(buf);
      var peak = 0.0;
      for (var i = buf.length ~/ 2; i < buf.length; i++) {
        peak = max(peak, buf[i].abs());
      }
      // Sine peak amplitude at -20 dBFS (peak, not RMS).
      final peakRef = pow(10, -20 / 20) * sqrt2;
      expect(20 * log(peak / peakRef) / ln10, closeTo(0, 0.5));
    });

    test('reset clears state', () {
      final c = CFilter(48000);
      final loud = Float32List.fromList(List.filled(4800, 1));
      c
        ..processInPlace(loud)
        ..reset();
      final quiet = Float32List(4800);
      c.processInPlace(quiet);
      for (final v in quiet) {
        expect(v, 0);
      }
    });
  });
}
