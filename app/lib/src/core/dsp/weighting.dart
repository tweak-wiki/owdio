import 'dart:math';
import 'dart:typed_data';

// Second-order IIR section (Direct Form I).
class _Biquad {
  _Biquad(this.b0, this.b1, this.b2, this.a1, this.a2);

  final double b0;
  final double b1;
  final double b2;
  final double a1;
  final double a2;
  double x1 = 0;
  double x2 = 0;
  double y1 = 0;
  double y2 = 0;

  double step(double x) {
    final y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1;
    x1 = x;
    y2 = y1;
    y1 = y;
    return y;
  }

  void reset() {
    x1 = 0;
    x2 = 0;
    y1 = 0;
    y2 = 0;
  }

  /// Complex magnitude at [freqHz] for [sampleRate].
  double magnitude(double freqHz, int sampleRate) {
    final w = 2 * pi * freqHz / sampleRate;
    final cw = cos(w);
    final sw = sin(w);
    final c2w = cw * cw - sw * sw;
    final s2w = 2 * cw * sw;
    final nr = b0 + b1 * cw + b2 * c2w;
    final ni = -(b1 * sw + b2 * s2w);
    final dr = 1 + a1 * cw + a2 * c2w;
    final di = -(a1 * sw + a2 * s2w);
    return sqrt((nr * nr + ni * ni) / (dr * dr + di * di));
  }
}

// RBJ cookbook highpass, Q = 0.5.
_Biquad _rbjHighpass(double f0, int sampleRate) {
  final w0 = 2 * pi * f0 / sampleRate;
  final alpha = sin(w0); // 2Q = 1
  final cw = cos(w0);
  final a0 = 1 + alpha;
  return _Biquad(
    (1 + cw) / 2 / a0,
    -(1 + cw) / a0,
    (1 + cw) / 2 / a0,
    -2 * cw / a0,
    (1 - alpha) / a0,
  );
}

// RBJ cookbook lowpass, Q = 0.5.
_Biquad _rbjLowpass(double f0, int sampleRate) {
  final w0 = 2 * pi * f0 / sampleRate;
  final alpha = sin(w0); // 2Q = 1
  final cw = cos(w0);
  final a0 = 1 + alpha;
  return _Biquad(
    (1 - cw) / 2 / a0,
    (1 - cw) / a0,
    (1 - cw) / 2 / a0,
    -2 * cw / a0,
    (1 - alpha) / a0,
  );
}

// Bilinear first-order highpass.
_Biquad _firstOrderHighpass(double fc, int sampleRate) {
  final k = tan(pi * fc / sampleRate);
  final a0 = 1 + k;
  return _Biquad(1 / a0, -1 / a0, 0, (k - 1) / a0, 0);
}

// Bilinear first-order lowpass.
_Biquad _firstOrderLowpass(double fc, int sampleRate) {
  final k = tan(pi * fc / sampleRate);
  final a0 = 1 + k;
  return _Biquad(k / a0, k / a0, 0, (k - 1) / a0, 0);
}

/// A frequency-weighting filter operating in place on a sample buffer.
abstract class WeightingFilter {
  /// Filters [samples] in place (no allocation).
  void processInPlace(Float32List samples);

  /// Clears delay-line state.
  void reset();
}

class _Cascade implements WeightingFilter {
  _Cascade(this.sampleRate, this.sections) {
    var mag = 1.0;
    for (final s in sections) {
      mag *= s.magnitude(1000, sampleRate);
    }
    gain = 1 / mag;
  }

  final int sampleRate;
  final List<_Biquad> sections;
  late final double gain;

  @override
  void processInPlace(Float32List samples) {
    for (var i = 0; i < samples.length; i++) {
      var y = samples[i];
      for (final s in sections) {
        y = s.step(y);
      }
      samples[i] = y * gain;
    }
  }

  @override
  void reset() {
    for (final s in sections) {
      s.reset();
    }
  }
}

/// A-weighting: RBJ HP 20.6 Hz + FO HP 107.7 Hz + FO HP 737.9 Hz +
/// RBJ LP 12194 Hz, normalized to 0 dB at 1 kHz.
class AFilter implements WeightingFilter {
  /// Creates an A-weighting filter for [sampleRate].
  AFilter(int sampleRate)
    : _inner = _Cascade(sampleRate, _sections(sampleRate));

  // The 12194 Hz lowpass is above Nyquist at low sample rates, where the
  // analog prototype passes the whole band, so it is left out there.
  static List<_Biquad> _sections(int sampleRate) {
    final sections = [
      _rbjHighpass(20.6, sampleRate),
      _firstOrderHighpass(107.7, sampleRate),
      _firstOrderHighpass(737.9, sampleRate),
    ];
    if (12194 < sampleRate / 2) {
      sections.add(_rbjLowpass(12194, sampleRate));
    }
    return sections;
  }

  final _Cascade _inner;

  @override
  void processInPlace(Float32List samples) => _inner.processInPlace(samples);

  @override
  void reset() => _inner.reset();
}

/// C-weighting: FO HP 20.6 Hz x2 + FO LP 12194 Hz x2,
/// normalized to 0 dB at 1 kHz.
class CFilter implements WeightingFilter {
  /// Creates a C-weighting filter for [sampleRate].
  CFilter(int sampleRate)
    : _inner = _Cascade(sampleRate, _sections(sampleRate));

  // See [AFilter._sections]: the lowpass is out of band at low rates.
  static List<_Biquad> _sections(int sampleRate) {
    final sections = [
      _firstOrderHighpass(20.6, sampleRate),
      _firstOrderHighpass(20.6, sampleRate),
    ];
    if (12194 < sampleRate / 2) {
      sections.addAll([
        _firstOrderLowpass(12194, sampleRate),
        _firstOrderLowpass(12194, sampleRate),
      ]);
    }
    return sections;
  }

  final _Cascade _inner;

  @override
  void processInPlace(Float32List samples) => _inner.processInPlace(samples);

  @override
  void reset() => _inner.reset();
}
