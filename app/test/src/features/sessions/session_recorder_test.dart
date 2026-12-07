import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owdio/src/core/audio/audio_capture.dart';
import 'package:owdio/src/core/audio/audio_route_monitor.dart';
import 'package:owdio/src/core/audio/audio_session_config.dart';
import 'package:owdio/src/core/audio/background_service.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dose/dose_alerts_controller.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';

import '../../../fixtures/synthetic_pcm.dart';
import '../../core/audio/audio_route_monitor_test.dart' show MockAudioSession;
import '../../core/dose/dose_alerts_controller_test.dart'
    show FakeAlertNotifier;
import 'fakes.dart';

final _fixedNow = DateTime.utc(2026, 11, 30, 20);

DriftSessionRepository memoryRepo() {
  final db = AppDatabase.forTesting(
    DatabaseConnection(NativeDatabase.memory()),
  );
  addTearDown(db.close);
  return DriftSessionRepository(db);
}

/// Feeds [frames] of steady sine through [meter].
void feedFrames(MeterController meter, int frames) {
  final pcm = sinePcm(seconds: (frames / 10).ceil() + 1);
  for (var f = 0; f < frames; f++) {
    final frame = Float32List(4800);
    for (var j = 0; j < 4800; j++) {
      frame[j] = pcm[f * 4800 + j];
    }
    meter.pushPcm(frame);
  }
}

/// Scriptable [AudioCapture] shared with main_test's launch tests.
class FakeAudioCapture implements AudioCapture {
  /// Creates capture emitting [sampleRate] frames or throwing [startError].
  FakeAudioCapture({this.sampleRate = captureSampleRate, this.startError});

  @override
  final int sampleRate;

  /// Error thrown by [start], if any.
  final Exception? startError;

  /// Frames emitted so far.
  final controller = StreamController<Float32List>.broadcast();

  /// Whether [start] ran.
  bool started = false;

  /// Whether [stop] ran.
  bool stopped = false;

  @override
  Future<Stream<Float32List>> start() async {
    if (startError != null) {
      throw startError!;
    }
    started = true;
    return controller.stream;
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }

  /// Emits one captured frame.
  void emit(Float32List frame) => controller.add(frame);

  /// Ends the stream (input gone).
  Future<void> end() => controller.close();

  /// Fails the stream (input error).
  void fail(Object error) => controller.addError(error);
}

/// Recording [BackgroundService] for lifecycle tests.
class FakeBackgroundService implements BackgroundService {
  /// Starts requested.
  int starts = 0;

  /// Stops requested.
  int stops = 0;

  @override
  Future<void> start({required String title, required String body}) async {
    starts++;
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

/// [FakeSessionRepository] that fails writes on demand.
class FailWriteRepository extends FakeSessionRepository {
  /// Creates failures: [appendFailures] and [markerFailures] throws,
  /// then [endError] from [endSession] when set.
  FailWriteRepository({
    this.appendFailures = 0,
    this.markerFailures = 0,
    this.endError,
  });

  /// Remaining appendSamples throws.
  int appendFailures;

  /// Remaining addMarker throws.
  int markerFailures;

  /// Thrown by endSession, if any.
  final Exception? endError;

  @override
  Future<void> appendSamples(
    int sessionId,
    List<LevelSamplesCompanion> rows,
  ) async {
    if (appendFailures > 0) {
      appendFailures--;
      throw Exception('disk full');
    }
    return super.appendSamples(sessionId, rows);
  }

  @override
  Future<void> addMarker({
    required int sessionId,
    required int offsetSeconds,
    required String kind,
    required String detail,
  }) async {
    if (markerFailures > 0) {
      markerFailures--;
      throw Exception('marker failed');
    }
    return super.addMarker(
      sessionId: sessionId,
      offsetSeconds: offsetSeconds,
      kind: kind,
      detail: detail,
    );
  }

  @override
  Future<void> endSession(int id, DateTime endedAt) {
    if (endError != null) {
      throw endError!;
    }
    return super.endSession(id, endedAt);
  }
}

void main() {
  late MeterController meter;
  late CalibrationController calibration;
  late MockAudioSession session;
  late StreamController<RouteInfo> routes;
  late AudioRouteMonitor monitor;

  setUp(() {
    meter = MeterController();
    addTearDown(meter.dispose);
    calibration = CalibrationController(clock: () => _fixedNow);
    addTearDown(calibration.dispose);
    session = MockAudioSession();
    routes = StreamController<RouteInfo>.broadcast();
    addTearDown(routes.close);
    when(() => session.configure()).thenAnswer((_) async {});
    when(() => session.reassert()).thenAnswer((_) async {});
    when(() => session.deactivate()).thenAnswer((_) async {});
    when(() => session.routeChanges()).thenAnswer((_) => routes.stream);
    monitor = AudioRouteMonitor(session: session);
    addTearDown(monitor.stop);
  });

  SessionRecorder recordOn(
    SessionRepository repo, {
    Future<int> Function()? storageBytes,
    AudioCapture? capture,
    BackgroundService? background,
    DateTime Function()? clock,
  }) {
    final recorder = SessionRecorder(
      meter: meter,
      repo: repo,
      calibration: calibration,
      routes: monitor,
      clock: clock ?? () => _fixedNow,
      storageBytes: storageBytes,
      capture: capture,
      background: background,
    );
    addTearDown(recorder.dispose);
    return recorder;
  }

  test('start opens a session, stop closes it', () async {
    final recorder = recordOn(memoryRepo());
    expect(recorder.isRecording, isFalse);

    expect(await recorder.start(), isTrue);
    expect(recorder.isRecording, isTrue);
    expect(recorder.sessionId, isNotNull);

    // Starting twice keeps the one session.
    expect(await recorder.start(), isTrue);

    await recorder.stop();
    expect(recorder.isRecording, isFalse);
    expect(recorder.sessionId, isNull);
    await recorder.stop(); // second stop is a no-op.
  });

  test('every tenth frame persists one ordered sample', () async {
    final repo = memoryRepo();
    final recorder = recordOn(repo);
    await monitor.start();
    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();

    await recorder.start();
    feedFrames(meter, 25);
    await pumpEventQueue();
    await recorder.stop();

    expect(recorder.elapsedSeconds, 2);
    final bundle = (await repo.sessionBundle(1))!;
    expect(bundle.session.startedAt.toUtc(), _fixedNow);
    expect(bundle.session.endedAt!.toUtc(), _fixedNow);
    expect(bundle.samples.map((s) => s.offsetSeconds), [0, 1]);
    expect(bundle.samples.first.device, 'BluetoothHFP');
    expect(bundle.samples.first.instantA.isFinite, isTrue);
  });

  test('samples snapshot the active envelope', () async {
    final repo = memoryRepo();
    final recorder = recordOn(repo);
    await calibration.selectEnvelope(
      const CalibrationKey(model: 'buds', mode: AncMode.off),
    );
    await calibration.saveManual(3);

    await recorder.start();
    feedFrames(meter, 10);
    await pumpEventQueue();
    await recorder.stop();

    final sample = (await repo.sessionBundle(1))!.samples.single;
    expect(sample.ancMode, AncMode.off.name);
    expect(sample.calibrated, isTrue);
    expect(sample.offsetDb, 3);
  });

  test('route and envelope crossings become markers', () async {
    final repo = memoryRepo();
    final recorder = recordOn(repo);
    await monitor.start();
    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();

    await recorder.start();
    feedFrames(meter, 10);
    await pumpEventQueue();
    routes.add(const RouteInfo('BuiltInMic'));
    await pumpEventQueue();
    await calibration.selectEnvelope(
      const CalibrationKey(model: 'buds', mode: AncMode.transparency),
    );
    feedFrames(meter, 10);
    await pumpEventQueue();
    await recorder.stop();

    final markers = (await repo.sessionBundle(1))!.markers;
    expect(markers.map((m) => m.kind), ['route', 'envelope']);
    expect(markers.first.detail, 'BluetoothHFP → BuiltInMic');
    expect(markers.first.offsetSeconds, 1);
    expect(recorder.markers, hasLength(2));
  });

  test('chart ticks freeze while backgrounded, samples continue', () async {
    final recorder = recordOn(memoryRepo());
    var ticks = 0;
    recorder.chartTick.addListener(() => ticks++);

    await recorder.start();
    feedFrames(meter, 10);
    await pumpEventQueue();
    expect(ticks, 1);

    recorder.appResumed = false;
    feedFrames(meter, 10);
    await pumpEventQueue();
    expect(ticks, 1);
    expect(recorder.elapsedSeconds, 2);

    recorder.appResumed = true;
    feedFrames(meter, 10);
    await pumpEventQueue();
    expect(ticks, 2);
    await recorder.stop();
  });

  test('start refuses past the storage cap', () async {
    final recorder = recordOn(
      memoryRepo(),
      storageBytes: () async => sessionStorageBlockBytes,
    );
    expect(await recorder.start(), isFalse);
    expect(recorder.isRecording, isFalse);
    expect(recorder.blockMessage, contains('2 GB'));

    final ok = recordOn(
      memoryRepo(),
      storageBytes: () async => sessionStorageBlockBytes - 1,
    );
    expect(await ok.start(), isTrue);
    await ok.stop();
  });

  test('recording without calibration or routes stays uncalibrated', () async {
    final repo = memoryRepo();
    final recorder = SessionRecorder(
      meter: meter,
      repo: repo,
      clock: () => _fixedNow,
    );
    addTearDown(recorder.dispose);

    await recorder.start();
    feedFrames(meter, 10);
    await pumpEventQueue();
    await recorder.stop();

    final sample = (await repo.sessionBundle(1))!.samples.single;
    expect(sample.device, 'unknown');
    expect(sample.calibrated, isFalse);
    expect(sample.offsetDb, 0);
  });

  test('recording feeds dose alerts and requests permission', () async {
    final repo = memoryRepo();
    final notifier = FakeAlertNotifier();
    final alerts = DoseAlertsController(notifier: notifier);
    addTearDown(alerts.dispose);
    final recorder = SessionRecorder(
      meter: meter,
      repo: repo,
      calibration: calibration,
      alerts: alerts,
      clock: () => _fixedNow,
    );
    addTearDown(recorder.dispose);

    await recorder.start();
    expect(notifier.permissionRequests, 1);
    feedFrames(meter, 20);
    await pumpEventQueue();
    await recorder.stop();

    // Two recorded seconds reached the tracker.
    expect(alerts.tracker.leqA.isFinite, isTrue);
    expect(alerts.dosePercent, greaterThanOrEqualTo(0));
  });

  test('capture switches the meter rate and feeds samples', () async {
    final repo = memoryRepo();
    final capture = FakeAudioCapture();
    addTearDown(capture.controller.close);
    final background = FakeBackgroundService();
    final recorder = recordOn(repo, capture: capture, background: background);

    expect(await recorder.start(), isTrue);
    expect(capture.started, isTrue);
    expect(background.starts, 1);
    verify(() => session.configure()).called(1);

    final pcm = sinePcm(seconds: 3, sampleRate: 16000);
    for (var f = 0; f < 20; f++) {
      final frame = Float32List(1600);
      for (var j = 0; j < 1600; j++) {
        frame[j] = pcm[f * 1600 + j];
      }
      capture.emit(frame);
    }
    await pumpEventQueue();
    await recorder.stop();

    expect(recorder.elapsedSeconds, 2);
    expect(capture.stopped, isTrue);
    expect(background.stops, 1);
    verify(() => session.deactivate()).called(1);
    final bundle = (await repo.sessionBundle(1))!;
    expect(bundle.samples, hasLength(2));
    expect(bundle.session.endedAt, isNotNull);
  });

  test('capture failure refuses with a mic message', () async {
    final repo = memoryRepo();
    final capture = FakeAudioCapture(startError: Exception('denied'));
    addTearDown(capture.controller.close);
    final recorder = recordOn(repo, capture: capture);

    expect(await recorder.start(), isFalse);
    expect(recorder.isRecording, isFalse);
    expect(recorder.blockMessage, contains('Microphone'));
    expect(await repo.sessionsNewestFirst(), isEmpty);
    verify(() => session.deactivate()).called(1);
  });

  test('input end auto-stops with a capture marker', () async {
    final repo = memoryRepo();
    final capture = FakeAudioCapture();
    addTearDown(capture.controller.close);
    final recorder = recordOn(repo, capture: capture);

    await recorder.start();
    final frame = Float32List(1600);
    for (var i = 0; i < 10; i++) {
      capture.emit(frame);
    }
    await pumpEventQueue();
    expect(recorder.elapsedSeconds, 1);

    await capture.end();
    for (var i = 0; i < 10; i++) {
      await pumpEventQueue();
    }
    expect(recorder.isRecording, isFalse);
    final bundle = (await repo.sessionBundle(1))!;
    expect(bundle.session.endedAt, isNotNull);
    expect(bundle.markers.single.kind, 'capture');
    expect(bundle.markers.single.detail, 'input ended');
  });

  test('input error auto-stops with a capture marker', () async {
    final repo = memoryRepo();
    final capture = FakeAudioCapture();
    addTearDown(capture.controller.close);
    final recorder = recordOn(repo, capture: capture);

    await recorder.start();
    capture.fail(StateError('mic died'));
    for (var i = 0; i < 10; i++) {
      await pumpEventQueue();
    }
    expect(recorder.isRecording, isFalse);
    final bundle = (await repo.sessionBundle(1))!;
    expect(bundle.markers.single.detail, 'input error');
  });

  test('wall-clock lag over 5 s logs a gap marker', () async {
    var now = _fixedNow;
    final repo = memoryRepo();
    final recorder = recordOn(repo, clock: () => now);

    await recorder.start();
    feedFrames(meter, 10);
    await pumpEventQueue();
    now = now.add(const Duration(seconds: 10));
    feedFrames(meter, 10);
    await pumpEventQueue();
    await recorder.stop();

    final markers = (await repo.sessionBundle(1))!.markers;
    expect(markers.map((m) => m.kind), contains('gap'));
    expect(markers.last.detail, '9s gap');
  });

  test('no gap marker within tolerance', () async {
    final repo = memoryRepo();
    final recorder = recordOn(repo);

    await recorder.start();
    feedFrames(meter, 20);
    await pumpEventQueue();
    await recorder.stop();

    expect((await repo.sessionBundle(1))!.markers, isEmpty);
  });

  test('a failed second is skipped while later seconds record', () async {
    final repo = FailWriteRepository(appendFailures: 1);
    final recorder = recordOn(repo);

    await recorder.start();
    feedFrames(meter, 30);
    await pumpEventQueue();
    await recorder.stop();

    expect(recorder.writeError, contains('disk full'));
    expect(recorder.elapsedSeconds, 2);
    final bundle = (await repo.sessionBundle(1))!;
    expect(bundle.samples.map((s) => s.offsetSeconds), [0, 1]);
    expect(bundle.session.endedAt, isNotNull);
    expect(recorder.isRecording, isFalse);
  });

  test('stop completes when closing the session fails', () async {
    final repo = FailWriteRepository(endError: Exception('disk full'));
    final recorder = recordOn(repo);

    await recorder.start();
    await recorder.stop();

    expect(recorder.writeError, contains('disk full'));
    expect(recorder.isRecording, isFalse);
    expect(recorder.sessionId, isNull);
  });

  test('auto-stop marker failure still stops the session', () async {
    final repo = FailWriteRepository(markerFailures: 1);
    final capture = FakeAudioCapture();
    addTearDown(capture.controller.close);
    final recorder = recordOn(repo, capture: capture);

    await recorder.start();
    await capture.end();
    for (var i = 0; i < 10; i++) {
      await pumpEventQueue();
    }

    expect(recorder.writeError, contains('marker failed'));
    expect(recorder.isRecording, isFalse);
    final bundle = (await repo.sessionBundle(1))!;
    expect(bundle.session.endedAt, isNotNull);
    expect(bundle.markers, isEmpty);
  });
}
