import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dsp/isolate.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';

import '../../../fixtures/synthetic_pcm.dart';
import 'pipeline_test.dart' show frameOf;

void main() {
  group('LevelPipeline offset switching', () {
    test('mid-session offset change shifts every output', () {
      final pipe = LevelPipeline();
      final pcm = sinePcm(seconds: 3);
      for (var f = 0; f < 20; f++) {
        pipe.pushFrame(frameOf(pcm, f, pipe.frameLength));
      }
      final before = pipe.snapshot();

      pipe.calibrationOffsetDb = 6;

      expect(pipe.instantA, closeTo(before.instantA + 6, 1e-9));
      expect(pipe.leqRolling, closeTo(before.leqRolling + 6, 1e-9));
      expect(pipe.peakC, closeTo(before.peakC + 6, 1e-9));
      // Held maxima re-render under the new offset.
      expect(pipe.maxHold, closeTo(before.maxHold + 6, 1e-9));

      // Frames pushed after the switch hold under the new offset too.
      pipe.pushFrame(frameOf(pcm, 20, pipe.frameLength));
      expect(pipe.maxHold, greaterThanOrEqualTo(before.maxHold + 6));
    });
  });

  group('PipelineIsolate offset switching', () {
    test('setCalibrationOffset shifts later snapshots', () async {
      final iso = await PipelineIsolate.spawn();
      try {
        final pcm = sinePcm(seconds: 3);
        final pipe = LevelPipeline();
        for (var f = 0; f < 10; f++) {
          final frame = frameOf(pcm, f, pipe.frameLength);
          pipe.pushFrame(frame);
          await iso.process(frame);
        }
        await iso.setCalibrationOffset(6);
        pipe.calibrationOffsetDb = 6;
        final frame = frameOf(pcm, 10, pipe.frameLength);
        pipe.pushFrame(frame);
        expect(await iso.process(frame), pipe.snapshot());
      } finally {
        iso.dispose();
      }
    });
  });

  group('MeterController offset switching', () {
    test('setCalibrationOffset shifts levels and notifies', () {
      final controller = MeterController();
      addTearDown(controller.dispose);
      final pcm = sinePcm(seconds: 2);
      const frameLength = 4800;
      for (var f = 0; f < 10; f++) {
        controller.pushPcm(frameOf(pcm, f, frameLength));
      }
      final before = controller.levels.instantA;

      var notified = false;
      controller
        ..addListener(() => notified = true)
        ..setCalibrationOffset(6);
      expect(controller.levels.instantA, closeTo(before + 6, 1e-9));
      expect(notified, isTrue);
    });

    group('MeterController sample rate', () {
      test('setSampleRate rebuilds, keeps offset, clears levels', () {
        final controller = MeterController();
        addTearDown(controller.dispose);
        final pcm = sinePcm(seconds: 2);
        for (var f = 0; f < 10; f++) {
          controller.pushPcm(frameOf(pcm, f, 4800));
        }
        controller.setCalibrationOffset(6);
        expect(controller.levels.instantA.isFinite, isTrue);

        var notified = false;
        controller
          ..addListener(() => notified = true)
          ..setSampleRate(16000);

        expect(notified, isTrue);
        // Fresh pipeline: silence until 1600-sample frames arrive.
        expect(controller.levels.instantA, double.negativeInfinity);
        final pcm16 = sinePcm(seconds: 2, sampleRate: 16000);
        controller.pushPcm(frameOf(pcm16, 0, 1600));
        expect(controller.levels.instantA, isNot(double.negativeInfinity));

        // Same rate again: no rebuild, no notify.
        notified = false;
        controller.setSampleRate(16000);
        expect(notified, isFalse);
      });
    });
  });
}
