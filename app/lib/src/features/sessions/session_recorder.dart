import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:owdio/src/core/audio/audio_route_monitor.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dose/dose_alerts_controller.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';

/// Warn about storage past 1 GB (spec 5.x: never silent, never auto-delete).
const int sessionStorageWarnBytes = 1000000000;

/// Refuse new sessions past 2 GB.
const int sessionStorageBlockBytes = 2000000000;

/// Frames per recorded second (100 ms frames).
const int _framesPerSample = 10;

/// Records per-second levels while metering, persisting as it goes.
///
/// Frame-driven (no timers): every tenth meter frame becomes one sample,
/// written through to [repo] in order. The chart repaints off [chartTick],
/// which freezes while [appResumed] is false so backgrounded/dimmed phones
/// keep metering without rendering.
class SessionRecorder extends ChangeNotifier {
  /// Creates a recorder writing [meter]'s levels into [repo].
  SessionRecorder({
    required this.meter,
    required this.repo,
    this.calibration,
    this.routes,
    this.alerts,
    DateTime Function()? clock,
    Future<int> Function()? storageBytes,
  }) : _clock = clock ?? DateTime.now,
       _storageBytes =
           storageBytes ?? (() async => (await repo.storageStats()).totalBytes);

  /// Live meter feeding the recording.
  final MeterController meter;

  /// Session persistence.
  final SessionRepository repo;

  /// Envelope/offset snapshots; null records uncalibrated samples.
  final CalibrationController? calibration;

  /// Route snapshots; null records `unknown` devices.
  final AudioRouteMonitor? routes;

  /// Dose alerts fed per recorded second, if any.
  final DoseAlertsController? alerts;

  final DateTime Function() _clock;
  final Future<int> Function() _storageBytes;
  final List<LevelSample> _samples = [];
  final List<SessionMarker> _markers = [];
  final ValueNotifier<int> _chartTick = ValueNotifier(0);
  Future<void> _queue = Future.value();

  bool _recording = false;
  int? _sessionId;
  int _frames = 0;
  String? _lastDevice;
  CalibrationKey? _lastEnvelope;

  /// Whether a session is recording.
  bool get isRecording => _recording;

  /// Open session id, or null when idle.
  int? get sessionId => _sessionId;

  /// Recorded seconds in the open session.
  int get elapsedSeconds => _samples.length;

  /// In-memory samples of the open session, oldest first.
  List<LevelSample> get samples => List.unmodifiable(_samples);

  /// In-memory markers of the open session, oldest first.
  List<SessionMarker> get markers => List.unmodifiable(_markers);

  /// Bumped per sample while [appResumed]; the chart listens to this.
  ValueListenable<int> get chartTick => _chartTick;

  /// Set by the app lifecycle observer; false freezes [chartTick].
  bool appResumed = true;

  /// Why the last [start] was refused, or null.
  String? blockMessage;

  /// Opens a session and starts sampling. False when storage is exhausted.
  Future<bool> start() async {
    if (_recording) {
      return true;
    }
    if (await _storageBytes() >= sessionStorageBlockBytes) {
      blockMessage =
          'Storage is full (over 2 GB of sessions). Export or delete '
          'sessions to record again.';
      notifyListeners();
      return false;
    }
    blockMessage = null;
    _samples.clear();
    _markers.clear();
    _frames = 0;
    _lastDevice = null;
    _lastEnvelope = null;
    _sessionId = await repo.startSession(startedAt: _clock());
    alerts?.reset();
    await alerts?.ensurePermission();
    _recording = true;
    meter.addListener(_onFrame);
    notifyListeners();
    return true;
  }

  /// Closes the open session, if any.
  Future<void> stop() async {
    if (!_recording) {
      return;
    }
    meter.removeListener(_onFrame);
    await _queue;
    await repo.endSession(_sessionId!, _clock());
    _recording = false;
    _sessionId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    meter.removeListener(_onFrame);
    _chartTick.dispose();
    super.dispose();
  }

  void _onFrame() {
    if (!_recording) {
      return;
    }
    _frames++;
    if (_frames % _framesPerSample != 0) {
      return;
    }
    // Serialized: samples must persist in offset order.
    _queue = _queue.then((_) => _recordSecond());
  }

  Future<void> _recordSecond() async {
    final levels = meter.levels;
    final state = calibration?.state;
    final device = routes?.currentRoute?.portType ?? 'unknown';
    final envelope = state?.active ?? CalibrationKey.unknown;
    final offset = _samples.length;
    await repo.appendSamples(_sessionId!, [
      LevelSamplesCompanion.insert(
        sessionId: _sessionId!,
        offsetSeconds: offset,
        instantA: levels.instantA,
        leq: levels.leqRolling,
        peakC: levels.peakC,
        device: device,
        ancMode: state?.active.mode.name ?? AncMode.unknown.name,
        calibrated: state?.isActiveCalibrated ?? false,
        offsetDb: state?.activeOffset ?? 0,
      ),
    ]);
    _samples.add(
      LevelSample(
        id: 0,
        sessionId: _sessionId!,
        offsetSeconds: offset,
        instantA: levels.instantA,
        leq: levels.leqRolling,
        peakC: levels.peakC,
        device: device,
        ancMode: state?.active.mode.name ?? AncMode.unknown.name,
        calibrated: state?.isActiveCalibrated ?? false,
        offsetDb: state?.activeOffset ?? 0,
      ),
    );
    await _markRoute(device, offset);
    await _markEnvelope(envelope, offset);
    await alerts?.addSample(
      instantA: levels.instantA,
      peakC: levels.peakC,
      ancMode: state?.active.mode.name ?? AncMode.unknown.name,
      calibrated: state?.isActiveCalibrated ?? false,
    );
    if (appResumed) {
      _chartTick.value++;
    }
    notifyListeners();
  }

  Future<void> _markRoute(String device, int offset) async {
    if (_lastDevice == null || _lastDevice == device) {
      _lastDevice = device;
      return;
    }
    final detail = '$_lastDevice → $device';
    _lastDevice = device;
    await _addMarker(kind: 'route', detail: detail, offset: offset);
  }

  Future<void> _markEnvelope(CalibrationKey envelope, int offset) async {
    if (_lastEnvelope == null || _lastEnvelope == envelope) {
      _lastEnvelope = envelope;
      return;
    }
    final detail = envelope.label;
    _lastEnvelope = envelope;
    await _addMarker(kind: 'envelope', detail: detail, offset: offset);
  }

  Future<void> _addMarker({
    required String kind,
    required String detail,
    required int offset,
  }) async {
    await repo.addMarker(
      sessionId: _sessionId!,
      offsetSeconds: offset,
      kind: kind,
      detail: detail,
    );
    _markers.add(
      SessionMarker(
        id: 0,
        sessionId: _sessionId!,
        offsetSeconds: offset,
        kind: kind,
        detail: detail,
      ),
    );
  }
}
