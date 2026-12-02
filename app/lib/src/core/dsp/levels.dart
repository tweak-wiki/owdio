import 'package:meta/meta.dart';

/// Immutable snapshot of the level pipeline outputs (all values in dB).
@immutable
class SplLevels {
  /// Creates an immutable snapshot of the pipeline outputs.
  const SplLevels({
    required this.instantA,
    required this.leqRolling,
    required this.maxHold,
    required this.peakC,
    required this.framesProcessed,
  });

  /// 125 ms exponential RMS of the A-weighted stream, plus offset.
  final double instantA;

  /// Trailing average over up to 600 frames, plus offset.
  final double leqRolling;

  /// Maximum [instantA] since reset.
  final double maxHold;

  /// Maximum C-weighted peak magnitude since reset, plus offset.
  final double peakC;

  /// Frames pushed since reset.
  final int framesProcessed;

  @override
  bool operator ==(Object other) =>
      other is SplLevels &&
      instantA == other.instantA &&
      leqRolling == other.leqRolling &&
      maxHold == other.maxHold &&
      peakC == other.peakC &&
      framesProcessed == other.framesProcessed;

  @override
  int get hashCode =>
      Object.hash(instantA, leqRolling, maxHold, peakC, framesProcessed);

  @override
  String toString() =>
      'SplLevels(instantA: $instantA, leqRolling: $leqRolling, '
      'maxHold: $maxHold, peakC: $peakC, '
      'framesProcessed: $framesProcessed)';
}
