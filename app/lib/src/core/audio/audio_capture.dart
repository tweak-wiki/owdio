import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

/// Capture rate agreed with the meter pipeline (mono 16 kHz).
const int captureSampleRate = 16000;

/// Live headset-mic PCM as 100 ms mono frames at [captureSampleRate].
abstract class AudioCapture {
  /// Stream rate; the meter rebuilds its pipeline to match on start.
  int get sampleRate;

  /// Starts capture; the returned stream ends when input does.
  Future<Stream<Float32List>> start();

  /// Stops capture.
  Future<void> stop();
}

/// [AudioCapture] backed by the record plugin (PCM16 mono).
///
/// record manages its own AVAudioSession category while streaming; the
/// route monitor re-asserts owdio's voiceChat config on every route change,
/// so the two converge instead of fighting.
class RecordAudioCapture implements AudioCapture {
  /// Wraps [recorder].
  RecordAudioCapture([AudioRecorder? recorder])
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  int get sampleRate => captureSampleRate;

  @override
  Future<Stream<Float32List>> start() async {
    final bytes = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: captureSampleRate,
        numChannels: 1,
      ),
    );
    return _frameSplitter(bytes);
  }

  @override
  Future<void> stop() => _recorder.stop().then((_) {});

  /// Slices a PCM16 byte stream into 100 ms float frames.
  static Stream<Float32List> frameSplitter(Stream<Uint8List> bytes) =>
      _frameSplitter(bytes);

  static Stream<Float32List> _frameSplitter(Stream<Uint8List> bytes) async* {
    const frameLength = captureSampleRate ~/ 10;
    final carry = <double>[];
    await for (final chunk in bytes) {
      final usable = chunk.lengthInBytes - chunk.lengthInBytes % 2;
      final data = chunk.buffer.asByteData(
        chunk.offsetInBytes,
        usable,
      );
      for (var i = 0; i < usable; i += 2) {
        carry.add(data.getInt16(i, Endian.little) / 32768);
      }
      while (carry.length >= frameLength) {
        yield Float32List.fromList(carry.sublist(0, frameLength));
        carry.removeRange(0, frameLength);
      }
    }
  }
}
