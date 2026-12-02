import 'package:flutter/foundation.dart';
import 'package:owdio/src/core/dsp/levels.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';

/// Owns the [LevelPipeline] behind the meter screen.
///
/// Live capture calls [pushPcm] with each frame. No timers and no
/// wall-clock live here; the pipeline is purely frame-driven.
class MeterController extends ChangeNotifier {
  /// Creates a controller around [pipeline], or a default [LevelPipeline].
  MeterController({LevelPipeline? pipeline})
    : _pipeline = pipeline ?? LevelPipeline();

  LevelPipeline _pipeline;

  /// Pushes one PCM frame through the pipeline and notifies listeners.
  ///
  /// The frame must hold exactly [LevelPipeline.frameLength] samples;
  /// anything else throws [ArgumentError] from the pipeline.
  void pushPcm(Float32List frame) {
    _pipeline.pushFrame(frame);
    notifyListeners();
  }

  /// Applies the active calibration envelope's offset and notifies.
  void setCalibrationOffset(double offsetDb) {
    _pipeline.calibrationOffsetDb = offsetDb;
    notifyListeners();
  }

  /// Rebuilds the pipeline for [sampleRate], keeping the offset and
  /// clearing held values. No-op when the rate already matches.
  void setSampleRate(int sampleRate) {
    if (sampleRate == _pipeline.frameLength * 10) {
      return;
    }
    _pipeline = LevelPipeline(
      sampleRate: sampleRate,
      calibrationOffsetDb: _pipeline.calibrationOffsetDb,
    );
    notifyListeners();
  }

  /// The latest computed levels.
  SplLevels get levels => _pipeline.snapshot();

  /// Clears held values (max hold, rolling average) and notifies listeners.
  void reset() {
    _pipeline.reset();
    notifyListeners();
  }
}
