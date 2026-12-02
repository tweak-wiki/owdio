import 'dart:math';

/// Dose alert levels, in percent of the NIOSH daily allowance.
const double doseWarnPercent = 50;

/// Dose alert levels, in percent of the NIOSH daily allowance.
const double doseLimitPercent = 100;

/// Peak alert level in dB(C).
const double peakAlertDbC = 140;

/// Levels below this contribute no dose (NIOSH 80 dB threshold).
const double doseThresholdDbA = 80;

/// UK HSE daily exposure action values, in dBA LEP,d.
const double hseLowerDbA = 80;

/// UK HSE daily exposure action values, in dBA LEP,d.
const double hseUpperDbA = 85;

/// Seconds of NIOSH reference duration (8 h).
const int _referenceSeconds = 8 * 3600;

/// NIOSH dose percent for per-second [instantA] levels.
///
/// 85 dBA for 8 h with a 3 dB exchange rate is 100%; levels under the
/// 80 dB threshold contribute nothing. Non-finite samples are skipped.
double dosePercentOf(Iterable<double> instantA) {
  var dose = 0.0;
  for (final level in instantA) {
    dose += _secondDose(level);
  }
  return dose;
}

double _secondDose(double levelA) {
  if (!levelA.isFinite || levelA < doseThresholdDbA) {
    return 0;
  }
  return 100 * pow(2, (levelA - 85) / 3) / _referenceSeconds;
}

/// Session exposure band against the UK HSE action values.
enum HseBand {
  /// Session Leq under 80 dBA.
  belowLower,

  /// Session Leq at least 80, under 85 dBA.
  between,

  /// Session Leq at or above 85 dBA.
  aboveUpper;

  /// Band for a session Leq in dBA.
  static HseBand of(double leqA) => !leqA.isFinite || leqA < hseLowerDbA
      ? HseBand.belowLower
      : leqA < hseUpperDbA
      ? HseBand.between
      : HseBand.aboveUpper;

  /// Short label for chips and exports.
  String get label => switch (this) {
    HseBand.belowLower => 'HSE below 80',
    HseBand.between => 'HSE 80–85',
    HseBand.aboveUpper => 'HSE 85+',
  };

  /// Full label for the session view.
  String get description => switch (this) {
    HseBand.belowLower => 'Below HSE lower action value (80 dBA)',
    HseBand.between => 'Between HSE action values (80–85 dBA)',
    HseBand.aboveUpper => 'Above HSE upper action value (85 dBA)',
  };
}

/// Incremental NIOSH dose accumulator fed one second at a time.
class DoseTracker {
  /// Creates an empty tracker.
  DoseTracker();

  double _dose = 0;
  double _energy = 0;
  int _finite = 0;

  /// Accumulated dose in percent of the daily allowance.
  double get dosePercent => _dose;

  /// Energy-mean Leq of the samples so far; −∞ when none finite.
  double get leqA => _finite == 0
      ? double.negativeInfinity
      : 10 * log(_energy / _finite) / ln10;

  /// HSE band of the Leq so far.
  HseBand get hseBand => HseBand.of(leqA);

  /// Folds one per-second [instantA] into the dose and Leq.
  void addSecond(double instantA) {
    _dose += _secondDose(instantA);
    if (instantA.isFinite) {
      _energy += pow(10, instantA / 10);
      _finite++;
    }
  }

  /// Clears dose and Leq for a new session.
  void reset() {
    _dose = 0;
    _energy = 0;
    _finite = 0;
  }
}
