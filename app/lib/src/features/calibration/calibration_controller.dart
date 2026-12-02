import 'package:flutter/foundation.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/calibration/calibration_store.dart';

/// Owns the [CalibrationState] behind the calibration screen.
///
/// Samples for guided-flow measurements arrive via [addSample] (fed from
/// live meter readings); no timers and no wall-clock live here beyond the
/// injected clock used to stamp saved records.
class CalibrationController extends ChangeNotifier {
  /// Creates a controller with [state], persisting through [store].
  ///
  /// A null [store] keeps everything in memory (widget tests, previews).
  CalibrationController({
    CalibrationState? state,
    CalibrationStore? store,
    DateTime Function()? clock,
  }) : _state = state ?? CalibrationState(),
       _store = store,
       _clock = clock ?? DateTime.now;

  final CalibrationState _state;
  final CalibrationStore? _store;
  final DateTime Function() _clock;
  final List<double> _samples = [];
  bool _measuring = false;

  /// Envelope set plus the active envelope.
  CalibrationState get state => _state;

  /// Whether a guided-flow measurement is collecting samples.
  bool get isMeasuring => _measuring;

  /// Samples collected toward [measurementSamples].
  int get sampleCount => _samples.length;

  /// True once [measurementSamples] samples have arrived.
  bool get measurementComplete => _samples.length >= measurementSamples;

  /// Stable mean of the collected samples, or null when unstable.
  double? get measuredLevel => stableMean(_samples);

  /// Loads persisted state into memory and notifies listeners.
  Future<void> load() async {
    final store = _store;
    if (store == null) {
      return;
    }
    final loaded = store.read();
    _state
      ..records.clear()
      ..records.addAll(loaded.records)
      ..active = loaded.active;
    notifyListeners();
  }

  /// Switches the active envelope, persists, and notifies.
  Future<void> selectEnvelope(CalibrationKey key) async {
    _state.select(key);
    await _persist();
    notifyListeners();
  }

  /// Saves a hand-entered offset against the active envelope.
  Future<void> saveManual(double offsetDb) => _save(
    CalibrationRecord(
      offsetDb: offsetDb,
      method: CalibrationMethod.manual,
      calibratedAt: _clock(),
    ),
  );

  /// Starts collecting samples for a guided-flow measurement.
  void beginMeasurement() {
    _samples.clear();
    _measuring = true;
    notifyListeners();
  }

  /// Adds one live level reading to the in-progress measurement, if any.
  void addSample(double levelDb) {
    if (!_measuring) {
      return;
    }
    _samples.add(levelDb);
    if (measurementComplete) {
      _measuring = false;
    }
    notifyListeners();
  }

  /// Discards the in-progress measurement and notifies.
  void cancelMeasurement() {
    _samples.clear();
    _measuring = false;
    notifyListeners();
  }

  /// Saves the collected measurement against [referenceDb] as [method].
  ///
  /// Throws [StateError] when the samples are unstable or missing.
  Future<void> saveMeasurement({
    required double referenceDb,
    required CalibrationMethod method,
  }) async {
    final measured = measuredLevel;
    if (measured == null) {
      throw StateError('no stable measurement to save');
    }
    await _save(
      CalibrationRecord(
        offsetDb: calibrationOffsetFor(
          measuredDb: measured,
          referenceDb: referenceDb,
        ),
        method: method,
        calibratedAt: _clock(),
      ),
    );
    cancelMeasurement();
  }

  Future<void> _save(CalibrationRecord record) async {
    _state.save(record);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() => _store?.write(_state) ?? Future.value();
}
