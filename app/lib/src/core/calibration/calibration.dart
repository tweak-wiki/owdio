/// Calibration envelopes: one offset per (device model, ANC mode).
///
/// No Flutter imports: safe for unit tests.
library;

import 'package:meta/meta.dart';

/// Smallest calibration offset, in dB: hot mics need little cut, and large
/// negative offsets would hide real exposure.
const double minCalibrationOffsetDb = -20;

/// Largest calibration offset, in dB: the offset maps digital full-scale
/// onto SPL, so quiet headset mics need large positive values.
const double maxCalibrationOffsetDb = 150;

/// Days after calibration when a re-calibration reminder is due.
const int calibrationExpiryDays = 365;

/// Level samples collected for one guided-flow measurement.
const int measurementSamples = 20;

/// Max spread across a measurement's samples for it to count as stable.
const double measurementToleranceDb = 1;

/// Clamps [offsetDb] to [minCalibrationOffsetDb]…[maxCalibrationOffsetDb].
double clampCalibrationOffset(double offsetDb) =>
    offsetDb.clamp(minCalibrationOffsetDb, maxCalibrationOffsetDb);

/// Offset that maps a [measuredDb] reading onto [referenceDb], clamped.
double calibrationOffsetFor({
  required double measuredDb,
  required double referenceDb,
}) => clampCalibrationOffset(referenceDb - measuredDb);

/// Mean of [samples] when every sample is finite and max-min stays within
/// [toleranceDb]; otherwise null (unstable — the user must re-measure).
///
/// shortcut: stability-only detection, no spectral check that the source is
/// a 1 kHz calibrator tone; upgrade to a Goertzel gate if false offsets
/// from room noise are ever reported.
double? stableMean(
  List<double> samples, {
  double toleranceDb = measurementToleranceDb,
}) {
  if (samples.isEmpty) {
    return null;
  }
  var min = samples[0];
  var max = samples[0];
  var sum = 0.0;
  for (final sample in samples) {
    if (!sample.isFinite) {
      return null;
    }
    if (sample < min) {
      min = sample;
    }
    if (sample > max) {
      max = sample;
    }
    sum += sample;
  }
  if (max - min > toleranceDb) {
    return null;
  }
  return sum / samples.length;
}

/// Headset noise-control mode; part of the calibration envelope key.
enum AncMode {
  /// Mode not reported (e.g. built-in mic fallback).
  unknown,

  /// Noise control off.
  off,

  /// Transparency / ambient aware.
  transparency,

  /// Adaptive noise control.
  adaptive,

  /// Full noise cancellation.
  noiseCancellation;

  /// Parses a mode previously written by [name]; anything else is [unknown].
  static AncMode parse(String? raw) {
    for (final mode in AncMode.values) {
      if (mode.name == raw) {
        return mode;
      }
    }
    return AncMode.unknown;
  }

  /// Short human label for pickers and badges.
  String get label => switch (this) {
    AncMode.unknown => 'Unknown',
    AncMode.off => 'Off',
    AncMode.transparency => 'Transparency',
    AncMode.adaptive => 'Adaptive',
    AncMode.noiseCancellation => 'Noise cancelling',
  };
}

/// (Device model, ANC mode) envelope key.
///
/// The model is user-entered or native-reported free text; matching is
/// exact after trimming. Empty model plus [AncMode.unknown] is the
/// fallback envelope for inputs the app cannot identify.
@immutable
class CalibrationKey {
  /// Creates an envelope key for [model] in ANC [mode].
  const CalibrationKey({required this.model, this.mode = AncMode.unknown});

  /// Decodes a key written by [toJson]; foreign shapes yield defaults.
  factory CalibrationKey.fromJson(Map<String, Object?> json) {
    final model = json['model'];
    final mode = json['mode'];
    return CalibrationKey(
      model: model is String ? model.trim() : '',
      mode: mode is String ? AncMode.parse(mode) : AncMode.unknown,
    );
  }

  /// Fallback envelope for unidentified inputs.
  static const CalibrationKey unknown = CalibrationKey(model: '');

  /// Device model, e.g. "AirPods Pro 3". Empty when unidentified.
  final String model;

  /// Noise-control mode the offset was measured under.
  final AncMode mode;

  /// Human label, e.g. "AirPods Pro 3 / Noise cancelling".
  String get label {
    if (model.isEmpty && mode == AncMode.unknown) {
      return 'Unknown device';
    }
    if (model.isEmpty) {
      return mode.label;
    }
    if (mode == AncMode.unknown) {
      return model;
    }
    return '$model / ${mode.label}';
  }

  /// Encodes this key for persistence.
  Map<String, Object?> toJson() => {'model': model, 'mode': mode.name};

  @override
  bool operator ==(Object other) =>
      other is CalibrationKey && model == other.model && mode == other.mode;

  @override
  int get hashCode => Object.hash(model, mode);

  @override
  String toString() => 'CalibrationKey($label)';
}

/// How a calibration offset was determined.
enum CalibrationMethod {
  /// Hand-entered offset, no measurement.
  manual,

  /// 94/114 dB @ 1 kHz acoustic calibrator coupled to the bud.
  acousticCalibrator,

  /// Side-by-side comparison against a reference meter.
  referenceMeter;

  /// Parses a method previously written by [name]; else [manual].
  static CalibrationMethod parse(String? raw) {
    for (final method in CalibrationMethod.values) {
      if (method.name == raw) {
        return method;
      }
    }
    return CalibrationMethod.manual;
  }

  /// Short human label for the calibration screen and exports.
  String get label => switch (this) {
    CalibrationMethod.manual => 'Manual',
    CalibrationMethod.acousticCalibrator => 'Acoustic calibrator',
    CalibrationMethod.referenceMeter => 'Reference meter',
  };
}

/// Calibrated offset for one envelope.
class CalibrationRecord {
  /// Creates a record; [offsetDb] is clamped to the calibration bounds.
  CalibrationRecord({
    required double offsetDb,
    required this.method,
    required this.calibratedAt,
  }) : offsetDb = clampCalibrationOffset(offsetDb);

  /// Decodes a record written by [toJson]; foreign shapes yield defaults.
  factory CalibrationRecord.fromJson(Map<String, Object?> json) {
    final offsetDb = json['offsetDb'];
    final method = json['method'];
    final calibratedAt = json['calibratedAt'];
    return CalibrationRecord(
      offsetDb: offsetDb is num ? offsetDb.toDouble() : 0,
      method: method is String
          ? CalibrationMethod.parse(method)
          : CalibrationMethod.manual,
      calibratedAt: calibratedAt is String
          ? DateTime.tryParse(calibratedAt) ??
                DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  /// Offset in dB applied to every derived level, within bounds.
  final double offsetDb;

  /// How the offset was determined.
  final CalibrationMethod method;

  /// When the offset was measured.
  final DateTime calibratedAt;

  /// Whether [now] is past the 12-month re-calibration reminder.
  bool isExpired(DateTime now) =>
      now.difference(calibratedAt) >= const Duration(days: 365);

  /// Encodes this record for persistence.
  Map<String, Object?> toJson() => {
    'offsetDb': offsetDb,
    'method': method.name,
    'calibratedAt': calibratedAt.toIso8601String(),
  };
}

/// The envelope set plus the active envelope.
///
/// Every envelope without a record reads 0 dB and counts as uncalibrated.
class CalibrationState {
  /// Creates state with [records], [active] defaulting to the fallback.
  CalibrationState({
    Map<CalibrationKey, CalibrationRecord>? records,
    CalibrationKey? active,
  }) : records = Map.of(records ?? {}),
       active = active ?? CalibrationKey.unknown;

  /// Known offsets by envelope.
  final Map<CalibrationKey, CalibrationRecord> records;

  /// Envelope levels are currently calibrated against.
  CalibrationKey active;

  /// Record for [active], or null when it is uncalibrated.
  CalibrationRecord? get activeRecord => records[active];

  /// Whether [active] has a stored offset.
  bool get isActiveCalibrated => activeRecord != null;

  /// Stored offset for [active], or 0 dB when uncalibrated.
  double get activeOffset => activeRecord?.offsetDb ?? 0;

  /// Whether [active]'s record is past its re-calibration reminder.
  bool isActiveExpired(DateTime now) => activeRecord?.isExpired(now) ?? false;

  /// Switches to [key]; true when the new envelope is uncalibrated.
  bool select(CalibrationKey key) {
    active = key;
    return !isActiveCalibrated;
  }

  /// Stores [record] against the active envelope.
  void save(CalibrationRecord record) {
    records[active] = record;
  }
}
