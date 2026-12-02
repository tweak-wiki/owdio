import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dsp/isolate.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';

import '../../../fixtures/synthetic_pcm.dart';
import 'pipeline_test.dart' show frameOf;

void main() {
  group('PipelineIsolate', () {
    test('roundtrip equals direct pipeline', () async {
      final direct = LevelPipeline(calibrationOffsetDb: 3);
      final iso = await PipelineIsolate.spawn(calibrationOffsetDb: 3);
      try {
        final pcm = sinePcm(seconds: 2);
        for (var f = 0; f < 20; f++) {
          final frame = frameOf(pcm, f, direct.frameLength);
          direct.pushFrame(frame);
          final via = await iso.process(frame);
          expect(via, direct.snapshot());
        }
      } finally {
        iso.dispose();
      }
    });

    test('rejects a second in-flight process call', () async {
      final iso = await PipelineIsolate.spawn();
      try {
        final frame = Float32List(4800);
        final first = iso.process(frame);
        expect(() => iso.process(frame), throwsStateError);
        await first;
      } finally {
        iso.dispose();
      }
    });

    test('second sample rate works', () async {
      final iso = await PipelineIsolate.spawn(sampleRate: 16000);
      try {
        const frameLength = 1600;
        final pcm = sinePcm(seconds: 1, sampleRate: 16000);
        var last = await iso.process(frameOf(pcm, 0, frameLength));
        for (var f = 1; f < 10; f++) {
          last = await iso.process(frameOf(pcm, f, frameLength));
        }
        expect(last.instantA, closeTo(rmsDbfs(pcm), 1.0));
      } finally {
        iso.dispose();
      }
    });
  });
}
