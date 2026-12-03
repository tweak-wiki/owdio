import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';

import '../../../fixtures/synthetic_pcm.dart';

void main() {
  test('sustained frames stay within the 10 ms budget', () {
    final pipeline = LevelPipeline();
    final pcm = sinePcm(seconds: 0.1);
    final frame = Float32List.fromList(pcm);

    // Warmup: filters settle, JIT compiles, scratch is touched.
    for (var i = 0; i < 500; i++) {
      pipeline.pushFrame(frame);
    }

    final sw = Stopwatch();
    var maxUs = 0;
    for (var i = 0; i < 5000; i++) {
      sw
        ..reset()
        ..start();
      pipeline.pushFrame(frame);
      sw.stop();
      if (sw.elapsedMicroseconds > maxUs) {
        maxUs = sw.elapsedMicroseconds;
      }
    }

    expect(maxUs, lessThan(10000), reason: 'worst frame ${maxUs}us');
    final levels = pipeline.snapshot();
    expect(levels.framesProcessed, 5500);
    expect(levels.instantA.isFinite, isTrue);
  });

  test('sustained frames retain no memory after warmup', () {
    final pipeline = LevelPipeline();
    final frame = Float32List.fromList(sinePcm(seconds: 0.1));
    for (var i = 0; i < 1000; i++) {
      pipeline.pushFrame(frame);
    }
    // Absorb one-time growth (coverage buffers, lazy VM state), then
    // measure a second identical window: only a per-frame leak grows it.
    for (var i = 0; i < 20000; i++) {
      pipeline.pushFrame(frame);
    }
    final before = ProcessInfo.currentRss;
    for (var i = 0; i < 20000; i++) {
      pipeline.pushFrame(frame);
    }
    final growth = ProcessInfo.currentRss - before;

    // Pure Dart exposes no per-frame allocation counter; retained-memory
    // growth is the observable proxy (transient garbage would also show as
    // GC pauses in the frame-time test above).
    expect(growth, lessThan(2 * 1024 * 1024), reason: 'grew ${growth}B');
    expect(pipeline.framesProcessed, 41000);
  });
}
