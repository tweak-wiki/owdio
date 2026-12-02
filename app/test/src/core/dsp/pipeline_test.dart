import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dsp/levels.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';

import '../../../fixtures/synthetic_pcm.dart';

Float32List frameOf(Float64List pcm, int frame, int frameLength) {
  final out = Float32List(frameLength);
  for (var i = 0; i < frameLength; i++) {
    out[i] = pcm[frame * frameLength + i];
  }
  return out;
}

void main() {
  group('SplLevels', () {
    test('value equality, hashCode and toString', () {
      const a = SplLevels(
        instantA: -20,
        leqRolling: -21,
        maxHold: -19,
        peakC: -17,
        framesProcessed: 3,
      );
      const b = SplLevels(
        instantA: -20,
        leqRolling: -21,
        maxHold: -19,
        peakC: -17,
        framesProcessed: 3,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('instantA'));
      expect(
        a,
        isNot(
          const SplLevels(
            instantA: -99,
            leqRolling: -21,
            maxHold: -19,
            peakC: -17,
            framesProcessed: 3,
          ),
        ),
      );
    });
  });

  group('LevelPipeline', () {
    test('frameLength derives from sample rate', () {
      expect(LevelPipeline().frameLength, 4800);
      expect(LevelPipeline(sampleRate: 16000).frameLength, 1600);
    });

    test('sine at 1 kHz matches closed-form RMS level', () {
      final pipe = LevelPipeline();
      final pcm = sinePcm(seconds: 3);
      final ref = rmsDbfs(pcm);
      for (var f = 0; f < 30; f++) {
        pipe.pushFrame(frameOf(pcm, f, pipe.frameLength));
      }
      expect(pipe.framesProcessed, 30);
      expect(pipe.instantA, closeTo(ref, 0.5));
      expect(pipe.leqRolling, closeTo(ref, 0.5));
      expect(pipe.snapshot().instantA, pipe.instantA);
    });

    test('noise level is near closed-form RMS and Leq == frame level', () {
      final pipe = LevelPipeline();
      final pcm = noisePcm(seconds: 3, seed: 7);
      final ref = rmsDbfs(pcm);
      for (var f = 0; f < 30; f++) {
        pipe.pushFrame(frameOf(pcm, f, pipe.frameLength));
      }
      // Broadband noise shifts under A-weighting; stays in a wide band.
      expect(pipe.instantA, closeTo(ref, 3.0));
      expect(pipe.leqRolling, closeTo(pipe.instantA, 1.0));
    });

    test('silence is negative infinity', () {
      final pipe = LevelPipeline();
      pipe.pushFrame(Float32List(pipe.frameLength));
      expect(pipe.instantA, double.negativeInfinity);
      expect(pipe.leqRolling, double.negativeInfinity);
      expect(pipe.maxHold, double.negativeInfinity);
      expect(pipe.peakC, double.negativeInfinity);
    });

    test('calibration offset shifts every level', () {
      final pipe = LevelPipeline(calibrationOffsetDb: 6);
      final pcm = sinePcm(seconds: 3);
      final ref = rmsDbfs(pcm);
      for (var f = 0; f < 30; f++) {
        pipe.pushFrame(frameOf(pcm, f, pipe.frameLength));
      }
      expect(pipe.instantA, closeTo(ref + 6, 0.5));
      expect(pipe.leqRolling, closeTo(ref + 6, 0.5));
      // Sine peak is 3.01 dB above its RMS level.
      expect(pipe.peakC, closeTo(ref + 3.01 + 6, 0.75));
    });

    test('maxHold and peakC hold until reset', () {
      final pipe = LevelPipeline();
      final loud = sinePcm(dbfs: -10, seconds: 2);
      for (var f = 0; f < 20; f++) {
        pipe.pushFrame(frameOf(loud, f, pipe.frameLength));
      }
      final heldMax = pipe.maxHold;
      final heldPeak = pipe.peakC;
      expect(heldMax, closeTo(-10, 0.75));
      // Sine peak is 3.01 dB above its RMS level.
      expect(heldPeak, closeTo(-10 + 3.01, 0.75));
      final quiet = sinePcm(dbfs: -40, seconds: 1);
      for (var f = 0; f < 10; f++) {
        pipe.pushFrame(frameOf(quiet, f, pipe.frameLength));
      }
      expect(pipe.instantA, lessThan(heldMax - 3));
      expect(pipe.maxHold, heldMax);
      expect(pipe.peakC, heldPeak);
      pipe.reset();
      expect(pipe.framesProcessed, 0);
      expect(pipe.maxHold, double.negativeInfinity);
      expect(pipe.peakC, double.negativeInfinity);
      expect(pipe.instantA, double.negativeInfinity);
      expect(pipe.leqRolling, double.negativeInfinity);
      expect(
        pipe.snapshot(),
        const SplLevels(
          instantA: double.negativeInfinity,
          leqRolling: double.negativeInfinity,
          maxHold: double.negativeInfinity,
          peakC: double.negativeInfinity,
          framesProcessed: 0,
        ),
      );
    });

    test('Leq uses a trailing 600-frame window (PCM not retained)', () {
      final pipe = LevelPipeline();
      final loud = sinePcm(dbfs: -10, seconds: 60);
      for (var f = 0; f < 600; f++) {
        pipe.pushFrame(frameOf(loud, f, pipe.frameLength));
      }
      expect(pipe.leqRolling, closeTo(-10, 0.5));
      final quiet = sinePcm(dbfs: -40, seconds: 60);
      for (var f = 0; f < 600; f++) {
        pipe.pushFrame(frameOf(quiet, f, pipe.frameLength));
      }
      // Old loud frames fully flushed: Leq == quiet level.
      expect(pipe.leqRolling, closeTo(-40, 0.5));
      expect(pipe.framesProcessed, 1200);
    });

    test('trailing average mixes old and new frames halfway', () {
      final pipe = LevelPipeline();
      final loud = sinePcm(dbfs: -10, seconds: 60);
      for (var f = 0; f < 600; f++) {
        pipe.pushFrame(frameOf(loud, f, pipe.frameLength));
      }
      final veryQuiet = sinePcm(dbfs: -40, seconds: 30);
      for (var f = 0; f < 300; f++) {
        pipe.pushFrame(frameOf(veryQuiet, f, pipe.frameLength));
      }
      // Expected: 10log10((300*E_loud + 300*E_quiet)/600), A-gain ~= 0.
      final eLoud = _energyOf(sinePcm(dbfs: -10, seconds: 1));
      final eQuiet = _energyOf(sinePcm(dbfs: -40, seconds: 1));
      final expected = 10 * log((eLoud + eQuiet) / 2) / ln10;
      expect(pipe.leqRolling, closeTo(expected, 0.75));
    });

    test('bad frame length throws ArgumentError', () {
      final pipe = LevelPipeline();
      expect(() => pipe.pushFrame(Float32List(3)), throwsArgumentError);
      expect(
        () => pipe.pushFrame(Float32List(pipe.frameLength + 1)),
        throwsArgumentError,
      );
      expect(pipe.framesProcessed, 0);
    });

    test('second sample rate works', () {
      final pipe = LevelPipeline(sampleRate: 16000);
      final pcm = sinePcm(seconds: 3, sampleRate: 16000);
      final ref = rmsDbfs(pcm);
      for (var f = 0; f < 30; f++) {
        pipe.pushFrame(frameOf(pcm, f, pipe.frameLength));
      }
      expect(pipe.instantA, closeTo(ref, 0.5));
      expect(pipe.leqRolling, closeTo(ref, 0.5));
    });
  });
}

double _energyOf(Float64List pcm) {
  var sum = 0.0;
  for (final v in pcm) {
    sum += v * v;
  }
  return sum / pcm.length;
}
