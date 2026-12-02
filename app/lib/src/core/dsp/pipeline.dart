import 'dart:math';
import 'dart:typed_data';

import 'package:owdio/src/core/dsp/levels.dart';
import 'package:owdio/src/core/dsp/weighting.dart';

/// Frames held for the rolling Leq (600 x 100 ms = 60 s).
const int _leqWindow = 600;

/// Level pipeline: A-weighted Fast levels plus C-weighted peak.
///
/// Time is measured in frames only; there is no wall-clock use, no audio
/// I/O, and the input PCM is never retained (the Leq ring holds one
/// scalar energy per frame).
class LevelPipeline {
  /// Creates a pipeline for [sampleRate] with [calibrationOffsetDb] added
  /// to every dB output.
  LevelPipeline({
    int sampleRate = 48000,
    this.calibrationOffsetDb = 0.0,
  }) : _frameLength = sampleRate ~/ 10,
       _alpha = 1 - exp(-1 / (sampleRate * 0.125)),
       _aFilter = AFilter(sampleRate),
       _cFilter = CFilter(sampleRate),
       _aScratch = Float32List(sampleRate ~/ 10),
       _cScratch = Float32List(sampleRate ~/ 10),
       _ring = Float64List(_leqWindow);

  /// Offset in dB added to every dB output.
  ///
  /// Mutable so envelope switches apply without rebuilding the pipeline.
  /// Held maxima track the un-offset stream, so every output (holds
  /// included) always reflects the current offset.
  double calibrationOffsetDb;
  final int _frameLength;
  final double _alpha;
  final AFilter _aFilter;
  final CFilter _cFilter;
  final Float32List _aScratch;
  final Float32List _cScratch;
  final Float64List _ring;
  int _head = 0;
  int _count = 0;
  double _sum = 0;
  double _meanSquare = 0;
  double _maxHold = double.negativeInfinity;
  double _peakLinear = 0;
  int _frames = 0;

  /// Samples per frame (100 ms).
  int get frameLength => _frameLength;

  /// 125 ms exponential RMS of the A-weighted stream, plus offset.
  double get instantA => _db10(_meanSquare) + calibrationOffsetDb;

  /// Trailing mean of frame energies over up to 600 frames, plus offset.
  double get leqRolling {
    if (_count == 0) {
      return double.negativeInfinity;
    }
    return _db10(_sum / _count) + calibrationOffsetDb;
  }

  /// Maximum [instantA] since reset, under the current offset.
  double get maxHold => _maxHold + calibrationOffsetDb;

  /// Maximum C-weighted peak magnitude since reset, plus offset.
  double get peakC => _peakLinear <= 0
      ? double.negativeInfinity
      : 20 * log(_peakLinear) / ln10 + calibrationOffsetDb;

  /// Frames pushed since reset.
  int get framesProcessed => _frames;

  /// Pushes one 100 ms mono frame through the pipeline.
  ///
  /// Throws [ArgumentError] unless `pcmMono.length == frameLength`.
  /// The buffer is copied into reused scratch space, never retained.
  void pushFrame(Float32List pcmMono) {
    if (pcmMono.length != _frameLength) {
      throw ArgumentError.value(
        pcmMono.length,
        'pcmMono.length',
        'must equal frameLength ($_frameLength)',
      );
    }
    _aScratch.setRange(0, _frameLength, pcmMono);
    _aFilter.processInPlace(_aScratch);
    _cScratch.setRange(0, _frameLength, pcmMono);
    _cFilter.processInPlace(_cScratch);
    var energy = 0.0;
    for (var i = 0; i < _frameLength; i++) {
      final a = _aScratch[i];
      _meanSquare += _alpha * (a * a - _meanSquare);
      energy += a * a;
      final c = _cScratch[i].abs();
      if (c > _peakLinear) {
        _peakLinear = c;
      }
    }
    energy /= _frameLength;
    if (_count == _leqWindow) {
      _sum -= _ring[_head];
    } else {
      _count++;
    }
    _ring[_head] = energy;
    _sum += energy;
    _head = (_head + 1) % _leqWindow;
    // Raw (un-offset) instant: the offset is applied in the getter, so
    // envelope switches re-render held values consistently.
    final instant = _db10(_meanSquare);
    if (instant > _maxHold) {
      _maxHold = instant;
    }
    _frames++;
  }

  /// Captures the current outputs.
  SplLevels snapshot() => SplLevels(
    instantA: instantA,
    leqRolling: leqRolling,
    maxHold: maxHold,
    peakC: peakC,
    framesProcessed: framesProcessed,
  );

  /// Clears filter state, meters, and the Leq window.
  void reset() {
    _aFilter.reset();
    _cFilter.reset();
    _ring.fillRange(0, _leqWindow, 0);
    _head = 0;
    _count = 0;
    _sum = 0;
    _meanSquare = 0;
    _maxHold = double.negativeInfinity;
    _peakLinear = 0;
    _frames = 0;
  }
}

double _db10(double energy) =>
    energy <= 0 ? double.negativeInfinity : 10 * log(energy) / ln10;
