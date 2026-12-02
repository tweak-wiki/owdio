import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/audio/audio_capture.dart';

/// Encodes [samples] (-1..1) as little-endian PCM16 bytes.
Uint8List pcm16Bytes(List<double> samples) {
  final bytes = Uint8List(samples.length * 2);
  final data = bytes.buffer.asByteData();
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(i * 2, (samples[i] * 32767).round(), Endian.little);
  }
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RecordAudioCapture.frameSplitter', () {
    test('splits chunks into 100 ms float frames', () async {
      final samples = List.generate(1600 * 2 + 400, (i) => i / 3200 - 0.5);
      final frames = await RecordAudioCapture.frameSplitter(
        Stream.value(pcm16Bytes(samples)),
      ).toList();

      expect(frames, hasLength(2));
      expect(frames.first.length, 1600);
      expect(frames.first[0], closeTo(samples[0], 1e-4));
      expect(frames[1][1599], closeTo(samples[3199], 1e-4));
    });

    test('carries partial frames across chunk boundaries', () async {
      final first = List.filled(1000, 0.25);
      final second = List.filled(1000, -0.25);
      final frames = await RecordAudioCapture.frameSplitter(
        Stream.fromIterable([pcm16Bytes(first), pcm16Bytes(second)]),
      ).toList();

      expect(frames, hasLength(1));
      expect(frames.single[999], closeTo(0.25, 1e-4));
      expect(frames.single[1000], closeTo(-0.25, 1e-4));
    });

    test('respects byte offsets and drops a trailing odd byte', () async {
      final full = pcm16Bytes([0.5, -0.5]);
      final view = Uint8List.view(full.buffer, 0, 3);
      final frames = await RecordAudioCapture.frameSplitter(
        Stream.value(view),
      ).toList();

      // One usable sample, no full frame.
      expect(frames, isEmpty);
    });

    test('empty stream yields no frames', () async {
      final frames = await RecordAudioCapture.frameSplitter(
        const Stream<Uint8List>.empty(),
      ).toList();
      expect(frames, isEmpty);
    });
  });

  test('capture rate matches the agreed constant', () {
    expect(RecordAudioCapture().sampleRate, captureSampleRate);
    expect(captureSampleRate, 16000);
  });
}
