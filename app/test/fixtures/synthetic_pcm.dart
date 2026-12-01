import 'dart:math';
import 'dart:typed_data';

// Deterministic synthetic PCM for tests (no audio hardware needed).
Float64List sinePcm({
  double freqHz = 1000,
  double dbfs = -20,
  double seconds = 1,
  int sampleRate = 48000,
}) {
  // Sine RMS = peak/sqrt(2); full-scale sine (peak 1) is -3.01 dBFS.
  final peak = pow(10, dbfs / 20) * sqrt2;
  final n = (seconds * sampleRate).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    out[i] = peak * sin(2 * pi * freqHz * i / sampleRate);
  }
  return out;
}

Float64List noisePcm({
  double dbfs = -20,
  double seconds = 1,
  int sampleRate = 48000,
  int seed = 0,
}) {
  final rng = Random(seed);
  final n = (seconds * sampleRate).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    out[i] = rng.nextDouble() * 2 - 1;
  }
  // Normalize by measured RMS, scale to target (deterministic via seed).
  var sum = 0.0;
  for (final v in out) {
    sum += v * v;
  }
  final scale = pow(10, dbfs / 20) / sqrt(sum / n);
  for (var i = 0; i < n; i++) {
    out[i] *= scale;
  }
  return out;
}

double rmsDbfs(Float64List pcm) {
  var sum = 0.0;
  for (final v in pcm) {
    sum += v * v;
  }
  return 20 * log(sqrt(sum / pcm.length)) / ln10;
}
